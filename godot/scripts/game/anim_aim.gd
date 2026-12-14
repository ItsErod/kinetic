extends SkeletonModifier3D
## KINETIC third person upper body layer (D26): runs on a soldier skeleton after the clips and the parkour layer, and
## makes bots and remote players read their aim: look_pitch bends the spine, neck and head, aim_amount raises the
## carbine to the shoulder, firing kicks the chest, reloading drops the support arm, turn_rate leans the chest.
## It fades out in parkour states (anim_tuning.gd AIM_SUPPRESS) where the clip owns the arms.
## Wiring: game/soldier_factory.gd adds one to every third person soldier (not the first person body, whose camera
## already shows the aim). Inputs come from the AnimController on the same body (last_inputs, the player anim state
## contract: look_pitch, aiming, aim_amount, firing, reloading, turn_rate, dead). Joins group "anim_aim".

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

var controller: Node = null
## Current weights, for debug readouts and tests: pitch (deg), aim (0 to 1), kick (deg), lean (deg), reload (0 to 1).
var amounts: Dictionary = {}

var _weight := 1.0
var _aim := 0.0
var _kick := 0.0
var _was_firing := false
var _reload := 0.0
var _seen_updates := -1


func _init() -> void:
	name = "AnimAim"
	add_to_group("anim_aim")


func _inputs() -> Dictionary:
	if controller == null or not is_instance_valid(controller):
		controller = null
		var sk := get_skeleton()
		if sk != null and sk.get_parent() != null:
			for c in sk.get_parent().get_children():
				if c is AnimationTree and "last_inputs" in c:
					controller = c
	if controller != null:
		var li = controller.get("last_inputs")
		if li is Dictionary:
			return li
	return {}


func _step(delta: float) -> float:
	if controller != null and "update_count" in controller:
		var n := int(controller.get("update_count"))
		if n == _seen_updates:
			return 0.0
		_seen_updates = n
		return float(controller.get("last_delta"))
	return delta


static func _add_rot(sk: Skeleton3D, bone: String, deg: Vector3) -> void:
	var i := sk.find_bone(bone)
	if i < 0 or deg == Vector3.ZERO:
		return
	sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion.from_euler(deg * (PI / 180.0)))


## Degrees each bone of the spine chain bends for a look pitch (radians, up positive).
static func pitch_split(look_pitch: float) -> Dictionary:
	var deg := clampf(rad_to_deg(look_pitch), -AnimTuning.AIM_PITCH_MAX, AnimTuning.AIM_PITCH_MAX)
	var out := {}
	for b in AnimTuning.AIM_PITCH_SPREAD:
		out[b] = deg * float(AnimTuning.AIM_PITCH_SPREAD[b])
	return out


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var inp := _inputs()
	delta = _step(delta)
	var state := str(controller.get("state")) if controller != null and "state" in controller else ""
	var want := 0.0 if (state in AnimTuning.AIM_SUPPRESS or bool(inp.get("dead", false))) else 1.0
	_weight = move_toward(_weight, want, AnimTuning.AIM_FADE * delta)
	var aim_target := float(inp.get("aim_amount", 1.0 if bool(inp.get("aiming", false)) else 0.0))
	_aim = move_toward(_aim, clampf(aim_target, 0.0, 1.0), 8.0 * delta) if delta > 0.0 else _aim
	var firing := bool(inp.get("firing", false))
	if firing and not _was_firing:
		_kick = AnimTuning.AIM_FIRE_KICK
	elif firing:
		_kick = maxf(_kick, AnimTuning.AIM_FIRE_KICK * 0.6)
	_was_firing = firing
	_kick = move_toward(_kick, 0.0, AnimTuning.AIM_FIRE_RECOVER * AnimTuning.AIM_FIRE_KICK * delta)
	_reload = move_toward(_reload, 1.0 if bool(inp.get("reloading", false)) else 0.0, 6.0 * delta)
	var w := _weight
	amounts = {"pitch": 0.0, "aim": _aim * w, "kick": _kick * w, "lean": 0.0, "reload": _reload * w}
	if w <= 0.0:
		return
	var split := pitch_split(float(inp.get("look_pitch", 0.0)))
	for b in split:
		_add_rot(sk, str(b), Vector3(float(split[b]) * w, 0, 0))
	amounts["pitch"] = rad_to_deg(float(inp.get("look_pitch", 0.0))) * w
	var lean := clampf(float(inp.get("turn_rate", 0.0)) * AnimTuning.AIM_TURN_LEAN, -AnimTuning.AIM_TURN_LEAN_MAX,
		AnimTuning.AIM_TURN_LEAN_MAX) * w
	amounts["lean"] = lean
	_add_rot(sk, "Chest", Vector3(_kick * w, 0, lean))
	var a := _aim * w * (1.0 - _reload)
	_add_rot(sk, "RightUpperArm", AnimTuning.AIM_RAISE_R_UPPER * a)
	_add_rot(sk, "RightLowerArm", AnimTuning.AIM_RAISE_R_LOWER * a)
	_add_rot(sk, "LeftUpperArm", AnimTuning.AIM_RAISE_L_UPPER * a + AnimTuning.AIM_RELOAD_L_UPPER * _reload * w)
	_add_rot(sk, "Head", Vector3(0, 0, -AnimTuning.AIM_HEAD_CANT * a))
