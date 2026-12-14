extends SceneTree
## D34: scripts/game/anim_lod.gd with 12 factory soldiers: near, mid, far and hidden levels, their update rates, the
## procedural layers off past near, the budget shrinking and restoring the distances, and unregister restoring.

const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const AnimLOD = preload("res://scripts/game/anim_lod.gd")
const DuetAnimTuning = preload("res://scripts/game/duet_anim_tuning.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var cam := Camera3D.new()
	cam.add_to_group("player_camera")
	cam.fov = 75.0
	root.add_child(cam)
	cam.position = Vector3(0, 1.6, 0)
	var f: Node = SoldierFactory.new()
	root.add_child(f)
	var lod: Node = AnimLOD.new()
	root.add_child(lod)
	lod.set_process(false)
	check(get_first_node_in_group("anim_lod") == lod, "joins group anim_lod")
	# 4 near, 4 mid, 2 far in front; 2 behind the camera.
	var spots := [Vector3(-1, 0, -5), Vector3(1, 0, -6), Vector3(0, 0, -8), Vector3(2, 0, -12),
		Vector3(-3, 0, -20), Vector3(3, 0, -25), Vector3(0, 0, -30), Vector3(-2, 0, -35),
		Vector3(0, 0, -60), Vector3(5, 0, -80), Vector3(0, 0, 10), Vector3(4, 0, 20)]
	var want := ["near", "near", "near", "near", "mid", "mid", "mid", "mid", "far", "far", "hidden", "hidden"]
	var soldiers: Array[Node3D] = []
	for i in spots.size():
		var s: Node3D = f.call("build_soldier", "red" if i % 2 == 0 else "blue", {})
		root.add_child(s)
		s.position = spots[i]
		s.call("set_anim_state", {"speed": 4.0, "on_floor": true})
		soldiers.append(s)
		lod.call("register", s)
	await process_frame
	check(int(lod.call("count")) == 12, "12 registered")
	var tree0: AnimationTree = SoldierFactory.controller_of(soldiers[0])
	check(tree0.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL, "manual mode while registered")
	var frames := 40
	for i in frames:
		lod.call("step", 1.0 / 60.0)
	for i in soldiers.size():
		check(str(lod.call("level_of", soldiers[i])) == want[i], "soldier %d is %s, got %s" % [i, want[i], lod.call("level_of", soldiers[i])])
	check(int(lod.call("updates_of", soldiers[0])) == frames, "near updates every frame")
	var mid_u := int(lod.call("updates_of", soldiers[4]))
	check(mid_u >= frames / 2 - 1 and mid_u <= frames / 2 + 1, "mid at half rate: %d" % mid_u)
	var far_u := int(lod.call("updates_of", soldiers[8]))
	check(far_u >= frames / 4 - 1 and far_u <= frames / 4 + 1, "far at a quarter rate: %d" % far_u)
	var hid_u := int(lod.call("updates_of", soldiers[10]))
	var expect_hidden := int(float(frames) / 60.0 * DuetAnimTuning.LOD_HIDDEN_HZ)
	check(absi(hid_u - expect_hidden) <= 1, "hidden at 5 Hz: %d" % hid_u)
	check(AnimLOD.layers_on(soldiers[0]) and not AnimLOD.layers_on(soldiers[4]) and not AnimLOD.layers_on(soldiers[8]), "IK layers only near")
	var stats: Dictionary = lod.call("get_stats")
	check(int(stats["count"]) == 12 and (stats["levels"] as Dictionary)["near"] == 4 and (stats["levels"] as Dictionary)["hidden"] == 2, "stats levels " + str(stats["levels"]))
	check(float(stats["avg_update_ms"]) > 0.0, "per bot cost measured: %.4f ms" % float(stats["avg_update_ms"]))
	print("anim_lod stats: avg %.4f ms per bot update, %.4f ms per frame" % [float(stats["avg_update_ms"]), float(stats["frame_ms"])])

	# Over budget: distances shrink, a near soldier at 12 m drops to mid.
	lod.call("set_budget_ms", 0.0)
	for i in 200:
		lod.call("step", 1.0 / 60.0)
	check(is_equal_approx(float(lod.get("lod_scale")), DuetAnimTuning.LOD_SCALE_MIN), "scale at its floor: %.2f" % float(lod.get("lod_scale")))
	check(str(lod.call("level_of", soldiers[3])) == "mid", "12 m soldier now mid")
	lod.call("set_budget_ms", 1000.0)
	for i in 300:
		lod.call("step", 1.0 / 60.0)
	check(is_equal_approx(float(lod.get("lod_scale")), 1.0), "scale back to 1")

	# Unregister restores the tree and the layers; freed soldiers drop out.
	lod.call("unregister", soldiers[4])
	var tree4: AnimationTree = SoldierFactory.controller_of(soldiers[4])
	check(tree4.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL and AnimLOD.layers_on(soldiers[4]), "unregister restores")
	soldiers[5].free()
	lod.call("step", 1.0 / 60.0)
	check(int(lod.call("count")) == 10, "freed soldier dropped")

	root.remove_child(lod)
	lod.free()
	check(tree0.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL, "leaving the tree restores")
	print("PASS test_anim_lod" if failures == 0 else "FAIL test_anim_lod (%d)" % failures)
	quit(0 if failures == 0 else 1)
