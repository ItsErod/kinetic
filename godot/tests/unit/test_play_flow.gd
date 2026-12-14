extends RefCounted
## Unit test for rerouted job c54: the play flow in scripts/flow/game_flow.gd and scripts/flow/screen_wipe.gd.
## Synchronous (the flow runs with fast on, so nothing waits). Run by tests/duet/test_duet_units.gd on godot-duet.

const GameFlow = preload("res://scripts/flow/game_flow.gd")
const ScreenWipe = preload("res://scripts/flow/screen_wipe.gd")
const TEST_PART := "res://scripts/game/anim_events.gd"


func _host() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	var h := Node3D.new()
	h.name = "PlayFlowHost"
	tree.root.add_child(h)
	return h


func _flow(host: Node) -> Node:
	var f: Node = GameFlow.new()
	f.set("fast", true)
	f.set("quit_enabled", false)
	f.set("parts", [TEST_PART])
	host.add_child(f)
	return f


func _done(h: Node) -> void:
	h.get_parent().remove_child(h)
	h.free()


func _count(n: Node) -> int:
	var c := 1
	for k in n.get_children():
		c += _count(k)
	return c


func test_wipe_instant() -> bool:
	var w: CanvasLayer = ScreenWipe.new()
	w.call("flash_to_black", 0.0)
	var ok: bool = is_equal_approx(float(w.call("alpha")), 1.0)
	w.call("fade_in", 0.0)
	ok = ok and is_equal_approx(float(w.call("alpha")), 0.0)
	w.free()
	return ok


func test_wipe_steps() -> bool:
	var w: CanvasLayer = ScreenWipe.new()
	w.call("flash_to_black", 0.4)
	w.call("step", 0.2)
	var mid := float(w.call("alpha"))
	w.call("step", 0.3)
	var ok: bool = mid > 0.1 and mid < 0.9 and is_equal_approx(float(w.call("alpha")), 1.0)
	ok = ok and not bool(w.call("is_busy"))
	w.call("show_linking", true)
	w.call("set_progress", 0.5)
	ok = ok and is_equal_approx(float(w.call("progress")), 0.5)
	w.free()
	return ok


func test_play_builds_hub() -> bool:
	var h := _host()
	var f := _flow(h)
	f.call("boot", false)
	var ok: bool = f.get("state") == "READY_ROOM"
	f.call("handle_action", "play", {})
	ok = ok and f.get("state") == "HUB" and bool(f.call("hub_built"))
	ok = ok and f.get("ready_room") == null and h.get_node_or_null("ReadyRoom") == null
	ok = ok and h.get_node_or_null("AnimEvents") != null
	var w: CanvasLayer = f.get("wipe")
	ok = ok and w != null and is_equal_approx(float(w.call("alpha")), 0.0) and not bool(f.call("is_busy"))
	_done(h)
	return ok


func test_leave_match_round_trip() -> bool:
	var h := _host()
	var f := _flow(h)
	f.call("boot", false)
	var before := _count(h)
	f.call("handle_action", "play", {})
	f.call("handle_action", "leave_match", {})
	var ok: bool = f.get("state") == "READY_ROOM" and not bool(f.call("hub_built"))
	ok = ok and h.get_node_or_null("AnimEvents") == null and f.get("ready_room") != null
	ok = ok and absi(_count(h) - before) <= 5
	# Play is ignored outside the ready room, leave_match outside the hub.
	f.call("handle_action", "leave_match", {})
	ok = ok and f.get("state") == "READY_ROOM"
	_done(h)
	return ok


func test_quit_fades_without_closing() -> bool:
	var h := _host()
	var f := _flow(h)
	f.call("handle_action", "quit", {})
	var w: CanvasLayer = f.get("wipe")
	var ok: bool = w != null and is_equal_approx(float(w.call("alpha")), 1.0)
	_done(h)
	return ok
