extends RefCounted
## Unit test for rerouted job c53: scripts/flow/game_flow.gd and scripts/flow/ready_room.gd (state changes and the skip
## flags). Synchronous. Run by tests/run_tests.gd where it exists, and by tests/duet/test_duet_units.gd on godot-duet.

const GameFlow = preload("res://scripts/flow/game_flow.gd")
const TEST_PART := "res://scripts/game/anim_events.gd"


func _flow(host: Node) -> Node:
	var f: Node = GameFlow.new()
	host.add_child(f)
	return f


func _host() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	var h := Node3D.new()
	h.name = "FlowTestHost"
	tree.root.add_child(h)
	return h


func _done(h: Node) -> void:
	h.get_parent().remove_child(h)
	h.free()


func test_skip_flags() -> bool:
	var ok := GameFlow.should_skip_menu(PackedStringArray(["--hub"]), "x11", "0")
	ok = ok and GameFlow.should_skip_menu(PackedStringArray(), "headless", "0")
	ok = ok and GameFlow.should_skip_menu(PackedStringArray(), "x11", "1")
	ok = ok and not GameFlow.should_skip_menu(PackedStringArray(), "x11", "0")
	ok = ok and not GameFlow.should_skip_menu(PackedStringArray(["--other"]), "windows", "0")
	return ok


func test_parts_list_lives_in_main() -> bool:
	var p := GameFlow.main_parts()
	return p.has("res://scripts/player/player.gd") and p.has("res://scripts/flow/game_flow.gd") == false


func test_skip_goes_straight_to_hub() -> bool:
	var h := _host()
	var f := _flow(h)
	f.set("parts", [TEST_PART, "res://scripts/does_not_exist.gd"])
	var seen: Array = []
	f.connect("state_changed", func(a: String, b: String) -> void: seen.append(a + ">" + b))
	f.call("boot", true)
	var ok: bool = f.get("state") == GameFlow.HUB and (f.get("hub_nodes") as Array).size() == 1
	ok = ok and seen == ["BOOT>LOADING_HUB", "LOADING_HUB>HUB"]
	ok = ok and f.get("ready_room") == null
	ok = ok and h.get_node_or_null("AnimEvents") != null
	_done(h)
	return ok


func test_ready_room_then_hub() -> bool:
	var h := _host()
	var f := _flow(h)
	f.set("parts", [TEST_PART])
	f.call("boot", false)
	var tree := Engine.get_main_loop() as SceneTree
	var ok: bool = f.get("state") == GameFlow.READY_ROOM
	var rr: Node3D = f.get("ready_room")
	ok = ok and rr != null and rr.is_in_group("ready_room")
	ok = ok and tree.get_nodes_in_group("player").is_empty()
	ok = ok and not f.call("hub_built")
	var cam: Camera3D = rr.get("camera")
	ok = ok and cam != null and cam.current
	var rig: Node = rr.get("rig")
	ok = ok and rig != null and rig.call("is_raised") and rig.get("ready_room_mode")
	var ui: Control = rr.get("ui")
	ok = ok and ui != null and ui.get("mode") == "main" and ui.call("current_page_id") == "main_menu"
	# Then the hub: ready room goes, parts come, states READY_ROOM > LOADING_HUB > HUB.
	var seen: Array = []
	f.connect("state_changed", func(a: String, b: String) -> void: seen.append(a + ">" + b))
	f.call("set_state", GameFlow.LOADING_HUB)
	f.call("free_ready_room")
	f.call("build_hub")
	f.call("set_state", GameFlow.HUB)
	ok = ok and seen == ["READY_ROOM>LOADING_HUB", "LOADING_HUB>HUB"]
	ok = ok and f.call("hub_built") and f.get("ready_room") == null
	_done(h)
	return ok
