extends SkeletonModifier3D
## KINETIC parkour procedural layer (D25): runs on the soldier skeleton after the clips play
## (game/anim_controller.gd) and adds what fixed clips cannot know:
##   - landing impact scaling: the harder the fall (impact speed from landed(runner, impact_speed) on group
##     "game_events", or the peak fall speed seen in the anim state), the deeper the pelvis drop, knee bend and lean,
##   - wall run lean that grows with speed, with the head kept closer to level,
##   - arms that lift out for balance as air_time grows in a fall,
##   - hand plants: both hands reach the ledge through a mantle (driven by mantle_t) and the left hand plants on the
##     obstacle through a vault, solved with two bone IK.
## The slide (legs visible), roll and slide kick are clips (game/anim_clips.gd, game/anim_clips_parkour.gd).
## Wiring: anim_controller.gd adds one as a child of the body's Skeleton3D when it enters the tree, so every
## controller driven body (first person body, bots, remote players) gets it. Inputs come from that controller's
## last_inputs (the player anim state contract: on_floor, vel_local, speed, wallrun_side, mantling, mantle_t,
## vaulting, air_time, optional mantle_height); set_inputs() feeds them directly when there is no controller.
## Joins group "anim_parkour". Numbers live in game/anim_tuning.gd (PK_*).

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")

## Where the inputs come from (an AnimController); found from the body when left empty.
var controller: Node = null
## Current landing squash weight (0 to 1), for debug readouts and tests.
var impact := 0.0
## Last hand plant targets in skeleton space, "left" and "right" (only while planting).
var plants: Dictionary = {}
## Per effect amounts from the last frame: land, wallrun_lean (deg), air_arms (deg), plant (0 to 1).
var last_amounts: Dictionary = {}

var _inputs: Dictionary = {}
var _has_inputs := false
var _impact_t := 0.0
var _impact_w := 0.0
var _air := false
var _peak_fall := 0.0
var _runner: Node = null
var _seen_updates := -1


func _init() -> void:
	name = "AnimParkour"
	add_to_group("anim_parkour")


func _ready() -> void:
	for n in get_tree().get_nodes_in_group("game_events"):
		if n.has_signal("landed") and not n.is_connected("landed", _on_landed):
			n.connect("landed", _on_landed)


## Feeds inputs directly (used when no controller drives this skeleton).
func set_inputs(d: Dictionary) -> void:
	_inputs = d
	_has_inputs = true


## The node whose landed signal counts (the followed player or bot). Signals for other runners are ignored.
func set_runner(n: Node) -> void:
	_runner = n


## 0 below PK_LAND_SOFT, 1 at PK_LAND_HARD and above.
static func land_weight(impact_speed: float) -> float:
	return clampf((absf(impact_speed) - AnimTuning.PK_LAND_SOFT) / (AnimTuning.PK_LAND_HARD - AnimTuning.PK_LAND_SOFT), 0.0, 1.0)


## Starts a landing squash for an impact speed (m/s). A weaker landing never cuts a stronger one short.
func notify_landed(impact_speed: float) -> void:
	var w := land_weight(impact_speed)
	if w <= 0.0:
		return
	if w >= _remaining_impact():
		_impact_w = w
		_impact_t = AnimTuning.PK_IMPACT_TIME


func _remaining_impact() -> float:
	if _impact_t <= 0.0:
		return 0.0
	var k := _impact_t / AnimTuning.PK_IMPACT_TIME
	return _impact_w * k * k


func _on_landed(runner: Node, impact_speed: float) -> void:
	var r := _runner
	if r == null and controller != null and "_follow" in controller:
		r = controller.get("_follow")
	if r != null and runner != r:
		return
	_air = false
	_peak_fall = 0.0
	notify_landed(impact_speed)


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


func _current_state() -> String:
	if controller != null and "state" in controller:
		return str(controller.get("state"))
	return ""


## Time step for this modification: the controller's own step when it drives us (so slow motion in the debug viewer
## and manual stepping in tests stay in sync with the clips), else the frame delta.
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
	delta = _step(delta)
	var state := _current_state()
	_track_air(inp)
	last_amounts = {}
	_apply_landing(sk, delta)
	_apply_wallrun(sk, inp, state)
	_apply_air(sk, inp, state)
	_apply_plants(sk, inp, state)


func _track_air(inp: Dictionary) -> void:
	if inp.is_empty():
		return
	var on_floor := bool(inp.get("on_floor", true))
	var vy := float(inp["vertical_speed"]) if inp.has("vertical_speed") else 0.0
	var v = inp.get("vel_local", Vector3.ZERO)
	if not inp.has("vertical_speed") and v is Vector3:
		vy = (v as Vector3).y
	if not on_floor:
		_air = true
		_peak_fall = maxf(_peak_fall, -vy)
	elif _air:
		_air = false
		notify_landed(_peak_fall)
		_peak_fall = 0.0


## Adds a rotation (degrees, YXZ euler, in the bone's own space) on top of the current pose.
static func _add_rot(sk: Skeleton3D, bone: String, deg: Vector3) -> void:
	var i := sk.find_bone(bone)
	if i < 0 or deg == Vector3.ZERO:
		return
	sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i) * Quaternion.from_euler(deg * (PI / 180.0)))


func _apply_landing(sk: Skeleton3D, delta: float) -> void:
	impact = _remaining_impact()
	_impact_t = maxf(_impact_t - delta, 0.0)
	if impact <= 0.0:
		return
	last_amounts["land"] = impact
	var hips := sk.find_bone("Hips")
	if hips >= 0:
		sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) + Vector3(0, -AnimTuning.PK_LAND_DROP * impact, 0))
	var knee := AnimTuning.PK_LAND_KNEE * impact
	for side in ["Left", "Right"]:
		_add_rot(sk, side + "UpperLeg", Vector3(knee * 0.55, 0, 0))
		_add_rot(sk, side + "LowerLeg", Vector3(-knee, 0, 0))
		_add_rot(sk, side + "Foot", Vector3(knee * 0.45, 0, 0))
	_add_rot(sk, "Spine", Vector3(-AnimTuning.PK_LAND_SPINE * impact, 0, 0))
	_add_rot(sk, "Head", Vector3(AnimTuning.PK_LAND_SPINE * 0.6 * impact, 0, 0))


## Extra wall run lean toward the wall (degrees) for a speed. side: -1 wall on the left, 1 on the right.
static func wallrun_extra(side: float, speed: float) -> float:
	if side == 0.0:
		return 0.0
	var k := clampf((speed - AnimTuning.PK_WALLRUN_SPEED_LO) / (AnimTuning.PK_WALLRUN_SPEED_HI - AnimTuning.PK_WALLRUN_SPEED_LO), 0.0, 1.0)
	return -signf(side) * AnimTuning.PK_WALLRUN_EXTRA_LEAN * k


func _apply_wallrun(sk: Skeleton3D, inp: Dictionary, state: String) -> void:
	var side := float(inp.get("wallrun_side", 0.0))
	if side == 0.0 or not (state == "" or state.begins_with("wallrun")):
		return
	var extra := wallrun_extra(side, float(inp.get("speed", 0.0)))
	if extra == 0.0:
		return
	last_amounts["wallrun_lean"] = extra
	_add_rot(sk, "Hips", Vector3(0, 0, extra))
	# Counter roll the head so the eyes stay nearer level (the clip already rolls it for the base lean).
	_add_rot(sk, "Head", Vector3(0, 0, -extra * AnimTuning.PK_WALLRUN_HEAD))


func _apply_air(sk: Skeleton3D, inp: Dictionary, state: String) -> void:
	if state != "fall" and not (state == "" and not bool(inp.get("on_floor", true))):
		return
	var k := clampf(float(inp.get("air_time", 0.0)) / AnimTuning.PK_AIR_ARMS_TIME, 0.0, 1.0)
	if k <= 0.0:
		return
	var a := AnimTuning.PK_AIR_ARMS * k
	last_amounts["air_arms"] = a
	_add_rot(sk, "LeftUpperArm", Vector3(a * 0.4, 0, -a))
	_add_rot(sk, "RightUpperArm", Vector3(a * 0.4, 0, a))


## How strongly the hands plant at a point of the move (0 to 1): blends in over the first PK_PLANT_BLEND of t and
## lets go between 0.45 and 0.7 for a vault (it pushes off early) or between 0.8 and 1 for a mantle.
static func plant_weight(t: float, vault: bool) -> float:
	var w_in := clampf(t / AnimTuning.PK_PLANT_BLEND, 0.0, 1.0)
	var r0 := 0.45 if vault else 0.8
	var r1 := 0.7 if vault else 1.0
	var w_out := clampf((r1 - t) / (r1 - r0), 0.0, 1.0)
	return w_in * w_out


## Hand plant target in skeleton space (body origin at the feet, facing -Z) for a side (-1 left, 1 right).
static func plant_target(t: float, height: float, vault: bool, sx: float) -> Vector3:
	if vault:
		# The obstacle passes under the body: the hand stays on its top while the body moves forward over it.
		var y := height + 0.04
		var z := lerpf(-AnimTuning.PK_PLANT_FORWARD, AnimTuning.PK_PLANT_FORWARD * 0.6, clampf(t, 0.0, 1.0))
		return Vector3(sx * AnimTuning.PK_PLANT_WIDTH * 0.6, y, z)
	# Mantle: the body climbs, so the ledge drops toward the hips and slides under the chest.
	var k := clampf(t, 0.0, 1.0)
	var ledge_y := height * (1.0 - k) + 0.05
	var z2 := lerpf(-AnimTuning.PK_PLANT_FORWARD, -0.06, k)
	return Vector3(sx * AnimTuning.PK_PLANT_WIDTH, maxf(ledge_y, 0.55), z2)


func _move_t(inp: Dictionary, state: String) -> float:
	if inp.has("mantle_t"):
		return clampf(float(inp["mantle_t"]), 0.0, 1.0)
	if controller != null and controller.has_method("play_position") and controller.has_method("clip_length"):
		var l := float(controller.call("clip_length", state))
		if l > 0.0:
			return clampf(float(controller.call("play_position")) / l, 0.0, 1.0)
	return 0.0


func _apply_plants(sk: Skeleton3D, inp: Dictionary, state: String) -> void:
	plants = {}
	var vault := bool(inp.get("vaulting", false)) or state == "vault"
	var mantle := (bool(inp.get("mantling", false)) or state == "mantle") and not vault
	if inp.has("mantle_height") and (vault or mantle):
		vault = float(inp["mantle_height"]) <= AnimTuning.VAULT_MAX_HEIGHT
		mantle = not vault
	if not vault and not mantle:
		return
	var t := _move_t(inp, state)
	var w := plant_weight(t, vault)
	if w <= 0.0:
		return
	var h := float(inp.get("mantle_height", AnimTuning.PK_VAULT_HEIGHT if vault else AnimTuning.PK_MANTLE_HEIGHT))
	last_amounts["plant"] = w
	var sides := [-1.0] if vault else [-1.0, 1.0]
	for sx in sides:
		var side := "Left" if sx < 0.0 else "Right"
		var target := plant_target(t, h, vault, sx)
		plants["left" if sx < 0.0 else "right"] = target
		solve_arm(sk, side, target, w)


## Two bone IK for one arm in skeleton space: places the hand bone at target, elbow out and back, blended by w.
## Bones point down their local -Y (rest offsets of the rig in game/soldier_body.gd).
static func solve_arm(sk: Skeleton3D, side: String, target: Vector3, w: float) -> void:
	var iu := sk.find_bone(side + "UpperArm")
	var il := sk.find_bone(side + "LowerArm")
	var ih := sk.find_bone(side + "Hand")
	if iu < 0 or il < 0 or ih < 0 or w <= 0.0:
		return
	var parent_g := sk.get_bone_global_pose(sk.get_bone_parent(iu))
	var upper_g := sk.get_bone_global_pose(iu)
	var s := upper_g.origin
	var a := sk.get_bone_rest(il).origin.length()
	var b := sk.get_bone_rest(ih).origin.length()
	var to := target - s
	var d := clampf(to.length(), 0.01, a + b - 0.001)
	var dir := to.normalized() if to.length() > 0.0001 else Vector3.DOWN
	var sx := -1.0 if side == "Left" else 1.0
	var pole := Vector3(sx * AnimTuning.PK_ELBOW_POLE.x, AnimTuning.PK_ELBOW_POLE.y, AnimTuning.PK_ELBOW_POLE.z)
	var n := pole - dir * pole.dot(dir)
	if n.length() < 0.0001:
		n = Vector3(sx, 0, 0)
	n = n.normalized()
	var cos_a := clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)
	var elbow := s + dir * (a * cos_a) + n * (a * sqrt(1.0 - cos_a * cos_a))
	var hand := s + dir * d
	# Upper arm: turn its current down axis onto the elbow direction.
	var ub := upper_g.basis.orthonormalized()
	var new_ub := Basis(Quaternion(-ub.y, (elbow - s).normalized())) * ub
	var lower_local := sk.get_bone_pose(il)
	var lb := (new_ub * lower_local.basis).orthonormalized()
	var new_lb := Basis(Quaternion(-lb.y, (hand - elbow).normalized())) * lb
	var q_up := (parent_g.basis.orthonormalized().inverse() * new_ub).get_rotation_quaternion()
	var q_lo := (new_ub.inverse() * new_lb).get_rotation_quaternion()
	sk.set_bone_pose_rotation(iu, sk.get_bone_pose_rotation(iu).slerp(q_up, w))
	sk.set_bone_pose_rotation(il, sk.get_bone_pose_rotation(il).slerp(q_lo, w))
