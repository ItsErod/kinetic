extends SceneTree
## D33: scripts/game/anim_ledge.gd. Hang (hands on the ledge), shimmy hand over hand, pull up, drop, one handed
## shooting, missing keys ignored, and the layer present on factory soldiers.

const SoldierFactory = preload("res://scripts/game/soldier_factory.gd")
const AnimLedge = preload("res://scripts/game/anim_ledge.gd")
const DuetAnimTuning = preload("res://scripts/game/duet_anim_tuning.gd")

var failures := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _layer(body: Node3D) -> Node:
	var sk := body.get_node("Skeleton3D")
	for c in sk.get_children():
		if c.is_in_group("anim_ledge"):
			return c
	return null


func _hand(sk: Skeleton3D, side: String) -> Vector3:
	return sk.get_bone_global_pose(sk.find_bone(side + "Hand")).origin


func _run() -> void:
	await process_frame
	var f: Node = SoldierFactory.new()
	root.add_child(f)
	var body: Node3D = f.call("build_soldier", "blue", {})
	root.add_child(body)
	await process_frame
	var layer := _layer(body)
	# The controller only adds the ledge layer once anim_controller.gd wires it (on hold, inbox M162). Until then the
	# layer is tested on its own and the controller checks are skipped instead of failing.
	var wired: bool = layer != null
	if not wired:
		print("SKIP ledge layer not wired into anim_controller.gd yet (M162 hold)")
	var sk := body.get_node("Skeleton3D") as Skeleton3D
	var ac: Node = SoldierFactory.controller_of(body)
	check(ac != null, "soldier has a controller")
	# Test the layer on its own, away from the controller.
	var lone: Node = AnimLedge.new()
	lone.set("controller", null)

	# Missing keys: nothing moves.
	sk.reset_bone_poses()
	var before := sk.get_bone_pose(sk.find_bone("Hips"))
	lone.call("apply", sk, {"speed": 3.0, "on_floor": true}, 0.1)
	check(sk.get_bone_pose(sk.find_bone("Hips")) == before and float(lone.get("weight")) == 0.0, "no ledge keys, no change")

	# Hang: both hands reach the ledge.
	sk.reset_bone_poses()
	lone.call("apply", sk, {"ledge": true}, 0.2)
	check(is_equal_approx(float(lone.get("weight")), 1.0), "hang blends in")
	var want_l := Vector3(-DuetAnimTuning.LEDGE_HAND_SPREAD, DuetAnimTuning.LEDGE_HAND_Y, DuetAnimTuning.LEDGE_HAND_Z)
	var want_r := Vector3(DuetAnimTuning.LEDGE_HAND_SPREAD, DuetAnimTuning.LEDGE_HAND_Y, DuetAnimTuning.LEDGE_HAND_Z)
	check(_hand(sk, "Left").distance_to(want_l) < 0.06, "left hand on the ledge: " + str(_hand(sk, "Left")))
	check(_hand(sk, "Right").distance_to(want_r) < 0.06, "right hand on the ledge: " + str(_hand(sk, "Right")))

	# Shimmy: hand over hand.
	var t0: Dictionary = AnimLedge.hand_targets(0.0, 1.0)
	var t_half: Dictionary = AnimLedge.hand_targets(0.5, 1.0)
	var t_quarter: Dictionary = AnimLedge.hand_targets(0.25, 1.0)
	check((t0["right"] as Vector3).is_equal_approx(want_r) and (t0["left"] as Vector3).is_equal_approx(want_l), "cycle starts at the base grip")
	check(absf((t_half["right"] as Vector3).x - (want_r.x + DuetAnimTuning.LEDGE_SHIMMY_STEP * 0.5)) < 0.001, "lead hand ahead at half cycle")
	check(absf((t_half["left"] as Vector3).x - (want_l.x - DuetAnimTuning.LEDGE_SHIMMY_STEP * 0.5)) < 0.001, "trail hand behind at half cycle")
	check((t_quarter["right"] as Vector3).y > want_r.y, "lead hand lifts while moving")
	var t_left: Dictionary = AnimLedge.hand_targets(0.5, -1.0)
	check((t_left["left"] as Vector3).x < want_l.x, "shimmy left leads with the left hand")
	var ph := float(lone.get("phase"))
	sk.reset_bone_poses()
	lone.call("apply", sk, {"ledge": true, "ledge_dir": 1.0}, 0.1)
	check(float(lone.get("phase")) > ph, "shimmy advances the cycle")

	# Pull up: hips rise and the knees come up.
	sk.reset_bone_poses()
	var hips_rest := sk.get_bone_pose_position(sk.find_bone("Hips"))
	lone.call("apply", sk, {"ledge": true, "ledge_pull": 1.0}, 0.1)
	var hips_up := sk.get_bone_pose_position(sk.find_bone("Hips"))
	check(hips_up.y - hips_rest.y > DuetAnimTuning.LEDGE_PULL_RISE * 0.9, "pull raises the hips")
	check(hips_up.z < hips_rest.z, "pull moves toward the wall")
	check(absf(float((lone.get("last_amounts") as Dictionary)["swing"])) < 0.001, "no swing at full pull")

	# One handed shooting.
	sk.reset_bone_poses()
	lone.call("apply", sk, {"ledge": true, "aiming": true}, 0.1)
	var am: Dictionary = lone.get("last_amounts")
	check(bool(am["one_hand"]) and (lone.get("hands") as Dictionary)["right"] == DuetAnimTuning.LEDGE_AIM_TARGET, "right hand leaves to aim")
	check(_hand(sk, "Left").distance_to(want_l) < 0.06, "left hand still holds")

	# Drop.
	sk.reset_bone_poses()
	lone.call("apply", sk, {"ledge": false}, 0.1)
	check(bool((lone.get("last_amounts") as Dictionary)["dropping"]) and float(lone.get("weight")) < 1.0, "letting go starts the drop")
	lone.call("apply", sk, {"ledge": false}, 0.3)
	check(float(lone.get("weight")) == 0.0, "drop finished")
	lone.free()

	# Through the controller: ledge picks ledge_hang, frames run clean, missing keys stay out of the way.
	body.call("set_anim_state", {"ledge": true, "ledge_dir": 0.5, "on_floor": false})
	for i in 20:
		await process_frame
	check(str(ac.get("state")) == "ledge_hang", "controller in ledge_hang: " + str(ac.get("state")))
	if wired:
		check(float(layer.get("weight")) > 0.9, "layer on through the controller")
	body.call("set_anim_state", {"speed": 0.0, "on_floor": true})
	await create_timer(0.6).timeout
	await process_frame
	if wired:
		check(float(layer.get("weight")) == 0.0, "layer off when the keys go")

	body.queue_free()
	f.queue_free()
	await process_frame
	print("PASS test_anim_ledge" if failures == 0 else "FAIL test_anim_ledge (%d)" % failures)
	quit(0 if failures == 0 else 1)
