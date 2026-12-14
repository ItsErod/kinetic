extends SceneTree
## Headless self test for D25: scripts/game/anim_clips_parkour.gd and scripts/game/anim_parkour.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_anim_parkour.gd (exits 0 on pass).

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const AnimClips = preload("res://scripts/game/anim_clips.gd")
const AnimClipsParkour = preload("res://scripts/game/anim_clips_parkour.gd")
const AnimParkour = preload("res://scripts/game/anim_parkour.gd")
const AnimController = preload("res://scripts/game/anim_controller.gd")
const SoldierBody = preload("res://scripts/game/soldier_body.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


## A body with a controller and its parkour layer, fed inputs by hand (controller processing is manual).
func make_rig(x: float) -> Array:
	var body: Node3D = SoldierBody.new()
	body.position = Vector3(x, 0, 0)
	root.add_child(body)
	var ac: AnimationTree = AnimController.new()
	ac.set("load_external", false)
	body.add_child(ac)
	ac.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	ac.set_process(false)
	var layer: Node = null
	for c in (body.get("skeleton") as Node).get_children():
		if c.is_in_group("anim_parkour"):
			layer = c
	return [body, ac, layer]


func feed(rig: Array, inputs: Dictionary, frames: int) -> void:
	var ac: AnimationTree = rig[1]
	for i in frames:
		ac.call("update", inputs, 1.0 / 60.0)
		ac.advance(1.0 / 60.0)
		await process_frame


## Bone position in body space as drawn (after the modifiers). Skeleton3D restores its unmodified pose after each
## update, so this reads the bone attachment, which follows the modified pose.
func bone_pos(rig: Array, bone: String) -> Vector3:
	var body: Node3D = rig[0]
	var sk: Skeleton3D = body.get("skeleton")
	var att: Node3D = sk.get_node(bone + "Part")
	return body.global_transform.affine_inverse() * att.global_position


func _run() -> void:
	await process_frame
	# Clips.
	var lib := AnimClips.build_library()
	var added := AnimClipsParkour.add_to(lib)
	check(added == ["roll", "slide_kick"], "adds roll and slide_kick, got %s" % str(added))
	for n in ["roll", "slide_kick"]:
		var a := lib.get_animation(n)
		check(a.get_track_count() == SoldierBody.BONE_COUNT + 1, n + " keys every bone plus the hips")
		check(is_equal_approx(a.length, float(AnimTuning.LEN[n])), n + " length from tuning")
		check(a.loop_mode == Animation.LOOP_NONE, n + " is a one shot")
	check(AnimClipsParkour.add_to(lib).is_empty(), "does not replace clips already there")
	check(AnimClipsParkour.add_to(lib, true).size() == 2, "replaces on request")
	# Pure helpers.
	check(AnimParkour.land_weight(AnimTuning.PK_LAND_SOFT - 1.0) == 0.0, "soft landing has no extra squash")
	check(AnimParkour.land_weight(AnimTuning.PK_LAND_HARD + 5.0) == 1.0, "hard landing is full")
	check(AnimParkour.land_weight(9.0) > AnimParkour.land_weight(7.0), "impact scaling grows with speed")
	check(AnimParkour.wallrun_extra(-1.0, AnimTuning.PK_WALLRUN_SPEED_HI) > 0.0, "left wall leans toward -X (positive Z roll)")
	check(AnimParkour.wallrun_extra(1.0, AnimTuning.PK_WALLRUN_SPEED_HI) < 0.0, "right wall leans the other way")
	check(absf(AnimParkour.wallrun_extra(1.0, AnimTuning.PK_WALLRUN_SPEED_HI)) > absf(AnimParkour.wallrun_extra(1.0, 6.0)),
		"lean grows with speed")
	check(AnimParkour.plant_weight(0.0, false) == 0.0 and AnimParkour.plant_weight(0.5, false) == 1.0
		and AnimParkour.plant_weight(1.0, false) == 0.0, "mantle plant blends in and out")
	check(AnimParkour.plant_weight(0.75, true) == 0.0, "vault hand releases early")

	# Controller wiring.
	var r1 := make_rig(0.0)
	var ac: AnimationTree = r1[1]
	check(r1[2] != null, "controller adds the parkour layer to the skeleton")
	check(ac.call("has_state", "roll") and ac.call("has_state", "slide_kick"), "controller has roll and slide_kick")
	check((ac.call("states") as Array).size() == AnimTuning.STATES.size(), "every tuning state has a clip")
	check(ac.call("add_procedural_layer") == r1[2], "only one layer per skeleton")
	await feed(r1, {"on_floor": true, "speed": 0.0}, 5)
	check(str(ac.get("state")) == "idle", "starts idle")
	await feed(r1, {"sliding": true, "slide_kick": true, "speed": 8.0}, 3)
	check(str(ac.get("state")) == "slide_kick", "slide_kick input plays the slide kick")

	# Big fall into a run rolls; the roll clip moves the hips low.
	await feed(r1, {"on_floor": false, "vel_local": Vector3(0, -16, -6), "speed": 6.0}, 10)
	await feed(r1, {"on_floor": true, "vel_local": Vector3(0, 0, -6), "speed": 6.0}, 12)
	check(str(ac.get("state")) == "roll", "hard landing at speed rolls, got %s" % str(ac.get("state")))

	# Landing impact scaling: a hard landing squashes lower than a soft one, standing still.
	var soft := make_rig(3.0)
	var hard := make_rig(6.0)
	await feed(soft, {"on_floor": false, "vel_local": Vector3(0, -7, 0)}, 8)
	await feed(hard, {"on_floor": false, "vel_local": Vector3(0, -12.5, 0)}, 8)
	await feed(soft, {"on_floor": true, "vel_local": Vector3.ZERO}, 3)
	await feed(hard, {"on_floor": true, "vel_local": Vector3.ZERO}, 3)
	var hs := bone_pos(soft, "Hips").y
	var hh := bone_pos(hard, "Hips").y
	print("hips after landing: soft %.3f hard %.3f" % [hs, hh])
	check(float((hard[2] as Node).get("impact")) > float((soft[2] as Node).get("impact")), "harder landing, bigger impact weight")
	check(hh < hs - 0.02, "harder landing squashes lower (%.3f vs %.3f)" % [hh, hs])
	await feed(hard, {"on_floor": true, "vel_local": Vector3.ZERO}, 40)
	check(float((hard[2] as Node).get("impact")) == 0.0, "the squash wears off")
	# A landed signal from the followed runner also drives it.
	var runner := Node3D.new()
	root.add_child(runner)
	(hard[2] as Node).call("set_runner", runner)
	print("remaining before: %.3f" % float((hard[2] as Node).call("_remaining_impact")))
	var stranger := Node.new()
	(hard[2] as Node).call("_on_landed", stranger, 20.0)
	stranger.free()
	check(float((hard[2] as Node).call("_remaining_impact")) == 0.0, "another runner's landing is ignored")
	(hard[2] as Node).call("_on_landed", runner, 20.0)
	check(float((hard[2] as Node).call("_remaining_impact")) > 0.9, "the followed runner's landing squashes")

	# Wall run lean grows with speed.
	var slow := make_rig(9.0)
	var fast := make_rig(12.0)
	await feed(slow, {"on_floor": false, "wallrun_side": -1.0, "speed": AnimTuning.PK_WALLRUN_SPEED_LO + 0.5}, 20)
	await feed(fast, {"on_floor": false, "wallrun_side": -1.0, "speed": AnimTuning.PK_WALLRUN_SPEED_HI}, 20)
	var ls := float(((slow[2] as Node).get("last_amounts") as Dictionary).get("wallrun_lean", 0.0))
	var lf := float(((fast[2] as Node).get("last_amounts") as Dictionary).get("wallrun_lean", 0.0))
	check(lf > ls and lf > 5.0, "faster wall run leans more (%.1f vs %.1f)" % [lf, ls])
	var head_fast := bone_pos(fast, "Head").x
	var head_slow := bone_pos(slow, "Head").x
	check(head_fast < head_slow, "the body leans toward the left wall (%.3f vs %.3f)" % [head_fast, head_slow])

	# Falling arms lift with air time.
	var air := make_rig(15.0)
	await feed(air, {"on_floor": false, "vel_local": Vector3(0, -3, 0), "air_time": 1.0}, 15)
	check(float(((air[2] as Node).get("last_amounts") as Dictionary).get("air_arms", 0.0)) > 30.0, "arms out after a long fall")

	# Mantle hand plants: both hands reach the ledge target.
	var m := make_rig(18.0)
	await feed(m, {"on_floor": true, "mantling": true, "mantle_t": 0.4, "mantle_height": 1.6}, 12)
	var plants: Dictionary = (m[2] as Node).get("plants")
	check(plants.has("left") and plants.has("right"), "mantle plants both hands")
	for side in ["Left", "Right"]:
		var target: Vector3 = plants[side.to_lower()]
		var hand := bone_pos(m, side + "Hand")
		check(hand.distance_to(target) < 0.06, side + " hand on the ledge (%.3f off)" % hand.distance_to(target))
	var elbow_l := bone_pos(m, "LeftLowerArm")
	check(elbow_l.x < bone_pos(m, "LeftUpperArm").x + 0.05, "left elbow points out, not across the body")
	# Vault: only the left hand plants.
	var v := make_rig(21.0)
	await feed(v, {"on_floor": true, "vaulting": true, "mantle_t": 0.2, "mantle_height": 0.9}, 12)
	var vp: Dictionary = (v[2] as Node).get("plants")
	check(vp.has("left") and not vp.has("right"), "vault plants the left hand only")
	check(bone_pos(v, "LeftHand").distance_to(vp["left"]) < 0.06, "left hand on the obstacle")

	# No drift: a constant pose stays constant over many frames (modifier results do not pile up).
	var still := make_rig(24.0)
	await feed(still, {"on_floor": true, "wallrun_side": 1.0, "speed": 9.0}, 10)
	var q1 := (still[0] as Node).get("skeleton").get_bone_pose_rotation(0) as Quaternion
	await feed(still, {"on_floor": true, "wallrun_side": 1.0, "speed": 9.0}, 30)
	var q2 := (still[0] as Node).get("skeleton").get_bone_pose_rotation(0) as Quaternion
	check(q1.angle_to(q2) < 0.2, "no accumulating rotation (%.3f rad)" % q1.angle_to(q2))

	for r in [r1, soft, hard, slow, fast, air, m, v, still]:
		(r[0] as Node).queue_free()
	runner.queue_free()
	await process_frame
	if failures == 0:
		print("PASS test_anim_parkour")
	quit(1 if failures > 0 else 0)
