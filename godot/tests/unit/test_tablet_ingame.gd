extends RefCounted
## Unit test for rerouted job c55: scripts/tablet/tablet_ingame.gd (toggle, never paused, move scale, fire block).
## Synchronous. Run by tests/duet/test_duet_units.gd on godot-duet.

const TabletIngame = preload("res://scripts/tablet/tablet_ingame.gd")


func _host() -> Node3D:
	var tree := Engine.get_main_loop() as SceneTree
	var h := Node3D.new()
	h.name = "IngameTabletHost"
	tree.root.add_child(h)
	var cam := Camera3D.new()
	cam.add_to_group("player_camera")
	h.add_child(cam)
	var p := Node3D.new()
	p.name = "FakePlayer"
	p.add_to_group("player")
	h.add_child(p)
	return h


func _tablet(h: Node3D) -> Node:
	var t: Node = TabletIngame.new()
	t.set("drive_mouse", false)
	h.add_child(t)
	return t


func _done(h: Node) -> void:
	h.get_parent().remove_child(h)
	h.free()


func test_toggle_twice() -> bool:
	var h := _host()
	var t := _tablet(h)
	var tree := h.get_tree()
	var ok: bool = bool(t.call("build"))
	t.call("toggle")
	ok = ok and bool(t.call("is_up")) and not tree.paused
	ok = ok and is_equal_approx(TabletIngame.move_scale(tree), 0.5) and TabletIngame.fire_blocked(tree)
	var p := h.get_node("FakePlayer")
	ok = ok and bool(p.get_meta("tablet_up", false)) and is_equal_approx(float(p.get_meta("tablet_move_scale", 1.0)), 0.5)
	var ui: Control = t.get("ui")
	ok = ok and str(ui.get("mode")) == "ingame"
	t.call("toggle")
	ok = ok and not bool(t.call("is_up")) and not tree.paused
	ok = ok and is_equal_approx(TabletIngame.move_scale(tree), 1.0) and not TabletIngame.fire_blocked(tree)
	ok = ok and not bool(p.get_meta("tablet_up", true))
	_done(h)
	return ok


func test_tab_action_and_resume() -> bool:
	var h := _host()
	var t := _tablet(h)
	t.call("build")
	var ev := InputEventAction.new()
	ev.action = "tablet"
	ev.pressed = true
	t.call("_input", ev)
	var ok: bool = bool(t.call("is_up"))
	t.call("_on_action", "resume", {})
	ok = ok and not bool(t.call("is_up"))
	_done(h)
	return ok


func test_tab_spam() -> bool:
	var h := _host()
	var t := _tablet(h)
	t.call("build")
	var rig: Node3D = t.get("rig")
	for i in 600:
		t.call("toggle")
		rig.call("step", 1.0 / 60.0)
	var ok: bool = not bool(t.call("is_up")) and not h.get_tree().paused
	ok = ok and is_equal_approx(TabletIngame.move_scale(h.get_tree()), 1.0)
	_done(h)
	return ok


func test_movement_keys_stay_with_player() -> bool:
	var h := _host()
	var t := _tablet(h)
	t.call("build")
	var dev: Node = (t.get("rig") as Node).get("device")
	var ok := true
	if InputMap.has_action("jump"):
		var k := InputEventKey.new()
		k.physical_keycode = KEY_SPACE
		k.keycode = KEY_SPACE
		k.pressed = true
		ok = bool(dev.call("is_skipped", k))
	var arrow := InputEventKey.new()
	arrow.keycode = KEY_UP
	arrow.physical_keycode = KEY_UP
	arrow.pressed = true
	ok = ok and not bool(dev.call("is_skipped", arrow))
	_done(h)
	return ok


func test_not_in_ready_room() -> bool:
	var h := _host()
	var t := _tablet(h)
	t.call("build")
	var rr := Node.new()
	rr.add_to_group("ready_room")
	h.add_child(rr)
	t.call("toggle")
	var ok: bool = not bool(t.call("is_up"))
	_done(h)
	return ok
