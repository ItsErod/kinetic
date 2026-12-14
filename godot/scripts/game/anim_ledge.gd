extends SkeletonModifier3D
## KINETIC ledge hang layer (D33): the animation side of ledge hanging, on the soldier skeleton after the clips and the
## parkour layer. The mechanic is a later job; this reads optional anim state keys and ignores them when missing:
##   ledge (bool)        hanging: both hands on the ledge (two bone IK), body swinging slightly
##   ledge_dir (-1 to 1) shimmy left or right, hand over hand, hips swaying toward the lead hand
##   ledge_pull (0 to 1) pull up into the mantle: hips rise toward the wall, elbows bend, knees come up
## Letting go (ledge false while hanging) is the drop: the layer blends out over LEDGE_DROP_TIME. With aiming or
## firing (contract keys) while hanging, the right hand leaves the ledge and points forward: one handed shooting.
## Wiring: anim_controller.gd adds one next to anim_parkour on every controller driven body. Inputs come from that
## controller's last_inputs; set_inputs() feeds them directly when there is no controller. Joins group "anim_ledge".
## Numbers live in game/duet_anim_tuning.gd (LEDGE_*).

const DuetAnimTuning = preload("res://scripts/game/duet_anim_tuning.gd")
const AnimParkour = preload("res://scripts/game/anim_parkour.gd")

var controller: Node = null
## Hang weight 0 to 1 (blends in on ledge, out on the drop).
var weight := 0.0
## Shimmy cycle position (cycles) and the hand targets of the last frame in skeleton space ("left", "right").
var phase := 0.0
var hands: Dictionary = {}
## Per effect amounts from the last frame: swing (deg), sway (deg), pull, one_hand (bool), dropping (bool).
var last_amounts: Dictionary = {}

var _inputs: Dictionary = {}
var _has_inputs := false
var _seen_updates := -1
var _time := 0.0
var _was_ledge := false


func _init() -> void:
	name = "AnimLedge"
	add_to_group("anim_ledge")


func set_inputs(d: Dictionary) -> void:
	_inputs = d
	_has_inputs = true


func _current_inputs() -> Dictionary:
	if controller == null or not is_instance_valid(controller):
		controller = null
		var sk := get_skeleton()
		if sk != null and sk.get_parent() != null:
			for c in sk.get_parent().get_children():
				if c is AnimationTree and "last_inputs" in c:
					controller = c
	if controller != null:
		var li = controller.get("last_inputs")
		if li is Dictionary and not (li as Dictionary).is_empty():
			return li
	return _inputs if _has_inputs else {}


func _step(delta: float) -> float:
	if controller != null and "update_count" in controller:
		var n := int(controller.get("update_count"))
		if n == _seen_updates:
			return 0.0
		_seen_updates = n
		return float(controller.get("last_delta"))
	return delta


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var inp := _current_inputs()
	apply(sk, inp, _step(delta))


## One frame of the layer on sk. Public so tests can drive it without a frame.
func apply(sk: Skeleton3D, inp: Dictionary, delta: float) -> void:
	var on_ledge := bool(inp.get("ledge", false)) or bool(inp.get("ledge_hang", false))
	var pull := clampf(float(inp.get("ledge_pull", 0.0)), 0.0, 1.0)
	var dir := clampf(float(inp.get("ledge_dir", 0.0)), -1.0, 1.0)
	_time += delta
	if on_ledge:
		weight = minf(weight + delta / DuetAnimTuning.LEDGE_BLEND_IN, 1.0)
	else:
		weight = maxf(weight - delta / DuetAnimTuning.LEDGE_DROP_TIME, 0.0)
	var dropping := not on_ledge and weight > 0.0
	_was_ledge = on_ledge
	last_amounts = {"pull": pull, "dropping": dropping, "one_hand": false, "swing": 0.0, "sway": 0.0}
	hands = {}
	if weight <= 0.0:
		return
	if on_ledge:
		phase += absf(dir) * DuetAnimTuning.LEDGE_SHIMMY_RATE * delta
	var w := weight
	var hips := sk.find_bone("Hips")
	# Body: pull rise toward the wall, swing (less as the pull goes on), sway toward the shimmy.
	var swing := sin(_time * TAU / DuetAnimTuning.LEDGE_SWING_PERIOD) * DuetAnimTuning.LEDGE_SWING_DEG * (1.0 - pull)
	var sway := dir * DuetAnimTuning.LEDGE_SHIMMY_SWAY_DEG * absf(sin(phase * TAU))
	last_amounts["swing"] = swing
	last_amounts["sway"] = sway
	if hips >= 0:
		var lift := Vector3(0, DuetAnimTuning.LEDGE_PULL_RISE * pull, DuetAnimTuning.LEDGE_PULL_FORWARD * -pull) * w
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + lift)
		var q := Quaternion.from_euler(Vector3(deg_to_rad(swing), 0, deg_to_rad(-sway)) * w)
		sk.set_bone_pose_rotation(hips, sk.get_bone_pose_rotation(hips) * q)
	if pull > DuetAnimTuning.LEDGE_PULL_KNEES:
		var k := (pull - DuetAnimTuning.LEDGE_PULL_KNEES) / (1.0 - DuetAnimTuning.LEDGE_PULL_KNEES) * w
		for side in ["Left", "Right"]:
			var up := sk.find_bone(side + "UpperLeg")
			var lo := sk.find_bone(side + "LowerLeg")
			if up >= 0:
				sk.set_bone_pose_rotation(up, sk.get_bone_pose_rotation(up) * Quaternion.from_euler(Vector3(deg_to_rad(DuetAnimTuning.LEDGE_PULL_KNEE_DEG * k), 0, 0)))
			if lo >= 0:
				sk.set_bone_pose_rotation(lo, sk.get_bone_pose_rotation(lo) * Quaternion.from_euler(Vector3(deg_to_rad(-DuetAnimTuning.LEDGE_PULL_KNEE_DEG * k), 0, 0)))
	# Hands: on the ledge, hand over hand while shimmying.
	var one_hand := on_ledge and pull <= 0.0 and (bool(inp.get("aiming", false)) or bool(inp.get("firing", false)) or float(inp.get("aim_amount", 0.0)) > 0.5)
	last_amounts["one_hand"] = one_hand
	var targets := hand_targets(phase, dir)
	hands = targets
	AnimParkour.solve_arm(sk, "Left", targets["left"], w)
	if one_hand:
		var aim := DuetAnimTuning.LEDGE_AIM_TARGET
		hands["right"] = aim
		AnimParkour.solve_arm(sk, "Right", aim, w)
	else:
		AnimParkour.solve_arm(sk, "Right", targets["right"], w)


## Hand targets in skeleton space for a shimmy cycle position and direction. The body moves at a steady speed, so
## relative to it the lead hand reaches ahead in the first half of a cycle and the trail hand catches up in the second.
static func hand_targets(cycle: float, dir: float) -> Dictionary:
	var base_y := DuetAnimTuning.LEDGE_HAND_Y
	var z := DuetAnimTuning.LEDGE_HAND_Z
	var spread := DuetAnimTuning.LEDGE_HAND_SPREAD
	var left := Vector3(-spread, base_y, z)
	var right := Vector3(spread, base_y, z)
	if absf(dir) < 0.01:
		return {"left": left, "right": right}
	var u := fposmod(cycle, 1.0)
	var s := signf(dir)
	var step := DuetAnimTuning.LEDGE_SHIMMY_STEP
	var lead_k := smoothstep(0.0, 1.0, clampf(u * 2.0, 0.0, 1.0))
	var trail_k := smoothstep(0.0, 1.0, clampf(u * 2.0 - 1.0, 0.0, 1.0))
	var lead := Vector3(s * (step * (lead_k - u)), DuetAnimTuning.LEDGE_SHIMMY_LIFT * sin(PI * clampf(u * 2.0, 0.0, 1.0)), 0)
	var trail := Vector3(s * (step * (trail_k - u)), DuetAnimTuning.LEDGE_SHIMMY_LIFT * sin(PI * clampf(u * 2.0 - 1.0, 0.0, 1.0)), 0)
	if s > 0.0:
		return {"left": left + trail, "right": right + lead}
	return {"left": left + lead, "right": right + trail}
