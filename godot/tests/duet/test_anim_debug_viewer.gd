extends SceneTree
## Headless self test for D27: scripts/game/anim_debug_viewer.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_anim_debug_viewer.gd (exits 0 on pass).

const Viewer = preload("res://scripts/game/anim_debug_viewer.gd")
const SoldierArmor = preload("res://scripts/game/soldier_armor.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	await process_frame
	var game_cam := Camera3D.new()
	root.add_child(game_cam)
	game_cam.current = true
	var player := Node3D.new()
	player.add_to_group("player")
	root.add_child(player)
	player.global_position = Vector3(10, 0, 0)

	var v: Node = Viewer.new()
	root.add_child(v)
	await process_frame
	check(get_first_node_in_group("anim_debug_viewer") == v, "viewer in its group")
	check(InputMap.has_action("anim_debug"), "anim_debug action registered")
	var keyed := false
	for ev in InputMap.action_get_events("anim_debug"):
		if ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_F12:
			keyed = true
	check(keyed, "anim_debug is on F12")
	check(not bool(v.get("is_open")), "starts closed")

	# F12 opens it.
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F12
	ev.pressed = true
	v.call("_unhandled_input", ev)
	await frames(3)
	check(bool(v.get("is_open")), "F12 opens the viewer")
	var soldier: Node3D = v.get("soldier")
	check(soldier != null and soldier.is_inside_tree(), "test soldier built")
	var cam: Camera3D = v.get("camera")
	check(cam != null and cam.current, "viewer camera is current")
	check((cam.cull_mask & (1 << (AnimTuning.BODY_LAYER_FIRST_PERSON - 1))) == 0, "camera skips the first person layer")
	check((cam.cull_mask & (1 << (AnimTuning.BODY_LAYER_THIRD_PERSON - 1))) != 0, "camera sees layer 20")
	var stage_pos: Vector3 = soldier.global_position
	check(absf(stage_pos.distance_to(player.global_position) - AnimTuning.VIEWER_STAGE_DISTANCE) < 0.01,
		"stage in front of the player")
	var to_player := (player.global_position - soldier.global_position).normalized()
	check((-soldier.global_transform.basis.z).dot(to_player) > 0.99, "soldier faces the player")

	# Every state can be shown.
	var list: Array = v.call("states")
	check(list.size() == AnimTuning.STATES.size(), "all states listed, got " + str(list.size()))
	for s in list:
		v.call("set_state_name", str(s))
		await frames(2)
		var ac: AnimationTree = v.call("controller")
		check(str(ac.get("state")) == str(s), "shows " + str(s) + ", playing " + str(ac.get("state")))
	v.call("set_state_name", "idle")
	v.call("cycle_state", 1)
	check(str(v.get("state_name")) == str(list[1]), "cycle_state steps forward")
	v.call("cycle_state", -2)
	check(str(v.get("state_name")) == str(list[list.size() - 1]), "cycle_state wraps")

	# Team, armor, weapon.
	v.call("cycle_team", 1)
	check(str(v.get("team")) == "blue" and str(soldier.get("team")) == "blue", "team cycles to blue")
	var first_helmet := str((v.get("armor") as Dictionary)["helmet"])
	v.call("cycle_armor", "helmet", 1)
	var kit: Dictionary = soldier.call("get_armor")
	var now_helmet := str((v.get("armor") as Dictionary)["helmet"])
	check(now_helmet != first_helmet, "helmet cycles")
	check(str(kit.get("helmet", "none")) == now_helmet or now_helmet == "none", "soldier wears the new helmet")
	for i in SoldierArmor.ids("helmet").size() + 1:
		v.call("cycle_armor", "helmet", 1)
	check(str((v.get("armor") as Dictionary)["helmet"]) == now_helmet, "helmet cycle wraps through none")
	var weapons: Array = v.call("weapon_ids")
	check(weapons.has("none"), "weapon list has none")
	v.call("cycle_weapon", 1)
	await frames(2)
	var rebuilt: Node3D = v.get("soldier")
	check(rebuilt != null and rebuilt.is_inside_tree() and str(rebuilt.get("team")) == "blue",
		"weapon change rebuilds with the same team")
	soldier = rebuilt

	# Speed, pause, scrub.
	v.call("set_state_name", "sprint")
	v.call("set_speed", 2.0)
	var ac2: AnimationTree = v.call("controller")
	check(is_equal_approx(float(ac2.get("debug_speed")), 2.0), "speed sets debug_speed")
	v.call("set_scrub", 0.5)
	await frames(2)
	check(bool(v.get("paused")) and float(ac2.get("debug_speed")) == 0.0, "scrub pauses")
	var r: Dictionary = v.call("readout")
	check(absf(float(r["time"]) - 0.5 * float(r["length"])) < 0.05, "scrub seeks to half the clip: " + str(r["time"]) +
		" of " + str(r["length"]))
	v.call("set_paused", false)
	check(is_equal_approx(float(ac2.get("debug_speed")), 2.0), "unpause restores speed")

	# Aim readout, skeleton overlay, body toggle.
	v.set("aim", 1.0)
	v.call("set_state_name", "idle")
	await frames(30)
	r = v.call("readout")
	check(r.has("aim") and float((r["aim"] as Dictionary)["aim"]) > 0.9, "aim reaches the soldier")
	check(r.has("blend") and not (r["blend"] as Dictionary).is_empty(), "blend weights read")
	check(int(r.get("tris", 0)) > 0, "triangle count read")
	var lines := int(v.call("draw_skeleton"))
	var sk: Skeleton3D = soldier.get("skeleton")
	check(lines == sk.get_bone_count() - 1, "one overlay line per bone link, got " + str(lines))
	var ov: MeshInstance3D = v.get("overlay")
	check(ov.mesh.get_surface_count() == 1, "overlay drawn")
	v.call("set_skeleton_visible", false)
	check(not ov.visible, "overlay hides")
	v.call("set_body_visible", false)
	var head_vis := false
	for c in sk.get_node("HeadPart").get_children():
		if c is GeometryInstance3D and (c as GeometryInstance3D).visible:
			head_vis = true
	check(not head_vis, "body hides")

	# Orbit and zoom stay in range.
	v.call("zoom", 100.0)
	check(is_equal_approx(float(v.get("distance")), AnimTuning.VIEWER_CAM_MAX), "zoom clamps")
	v.call("orbit", 30.0, 500.0)
	check(float(v.get("cam_pitch")) <= 80.0, "orbit pitch clamps")

	# F12 again closes it and gives the camera back.
	v.call("_unhandled_input", ev)
	await frames(3)
	check(not bool(v.get("is_open")), "F12 closes the viewer")
	check(game_cam.current, "game camera restored")
	check(get_nodes_in_group("anim_debug_viewer").size() == 1 and v.get("soldier") == null, "soldier freed")
	v.call("open")
	await frames(2)
	check(bool(v.get("is_open")) and v.get("soldier") != null, "opens again")
	v.call("close")
	await frames(2)

	print("test_anim_debug_viewer: " + ("PASS" if failures == 0 else "FAIL (" + str(failures) + ")"))
	quit(0 if failures == 0 else 1)
