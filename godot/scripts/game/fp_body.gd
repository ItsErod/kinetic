extends Node3D
## KINETIC first-person body awareness (Mirror's Edge style): the local player sees their own torso, legs and feet
## when looking down and during slides, vaults and wallruns.
## Wiring: PARTS entry "res://scripts/game/fp_body.gd" after the player. Joins group "fp_body".
## It finds the player (group "player", duck typed: head, camera, velocity, ability children, get_anim_state()),
## builds a soldier body (game/soldier_body.gd) on visual layer 19 with an animation controller
## (game/anim_controller.gd), hands it to player.attach_body(body, true) when the player has it (else adds it as a
## child), and each frame:
##   1. lines the body up so its head bone sits at the camera (within limits, see anim_tuning.gd FP_*),
##   2. hides the head, neck and arms for the local view (they still cast shadows; viewmodel arms replace the arms),
##   3. adds camera bob and roll tied to the animation state. Bob and roll are added on top of what other scripts
##      write (it adds the change since last frame), and the vertical bob and landing dip go to
##      fx/camera_fov_kick.gd instead when that node is under the camera.
## It never writes head.rotation.x, head.position or camera.rotation (player.gd owns those).

signal body_ready(body: Node3D)

const AnimTuning = preload("res://scripts/game/anim_tuning.gd")
const SoldierBody = preload("res://scripts/game/soldier_body.gd")
const AnimController = preload("res://scripts/game/anim_controller.gd")

## Turn the camera bob and roll off (the body still shows).
@export var camera_effects := true

var player: Node3D = null
var body: Node3D = null
var controller: AnimationTree = null

var _offset := Vector3(0, 0, AnimTuning.FP_BODY_BACK)
var _bob_amp := 0.0
var _tilt := 0.0
var _dip := 0.0
var _applied_pos := Vector3.ZERO
var _applied_roll := 0.0
var _was_air := false
var _peak_fall := 0.0


func _init() -> void:
	add_to_group("fp_body")


func _ready() -> void:
	_try_attach()


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		player = null
		body = null
		_try_attach()
		return
	tick(delta)


func _try_attach() -> void:
	var p: Node = get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	if p is Node3D:
		attach(p as Node3D)


## Builds the body under a player. Safe to call again with another player.
func attach(p: Node3D) -> void:
	if body != null and is_instance_valid(body):
		if player != null and is_instance_valid(player) and player.has_method("detach_body"):
			player.call("detach_body")
		body.queue_free()
	player = p
	body = SoldierBody.new()
	body.name = "FirstPersonBody"
	body.set("team", team_of(p))
	body.call("set_visual_layer", AnimTuning.BODY_LAYER_FIRST_PERSON)
	# player.attach_body(node, first_person) (docs/kb/05-decisions.md, body attach and layers) when it exists.
	if p.has_method("attach_body"):
		p.call("attach_body", body, true)
	if body.get_parent() == null:
		p.add_child(body)
	body.position = _offset
	controller = AnimController.new()
	body.add_child(controller)
	controller.call("follow", p)
	body.call("set_first_person", true)
	for b in AnimTuning.FP_SHADOW_ONLY:
		if body.has_method("set_part_shadow_only"):
			# Covers the armor on that bone too (helmet, shoulder guards).
			body.call("set_part_shadow_only", b, true)
			continue
		var mi: MeshInstance3D = (body.get("parts") as Dictionary).get(b)
		if mi != null:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_applied_pos = Vector3.ZERO
	_applied_roll = 0.0
	body_ready.emit(body)


## Team from meta "team" on the player, else the first team_manager's team_of(player).
static func team_of(p: Node) -> String:
	if p.has_meta("team"):
		return str(p.get_meta("team"))
	if p.is_inside_tree():
		var tm := p.get_tree().get_first_node_in_group("team_manager")
		if tm != null and tm.has_method("team_of"):
			return str(tm.call("team_of", p))
	return ""


func head_node() -> Node3D:
	return player.get("head") as Node3D if player != null and "head" in player else null


func camera_node() -> Camera3D:
	return player.get("camera") as Camera3D if player != null and "camera" in player else null


## World position of the body's eye point (head bone plus FP_EYE_OFFSET).
func eye_point() -> Vector3:
	var sk: Skeleton3D = body.get("skeleton")
	var i := sk.find_bone("Head")
	var head_pose := sk.get_bone_global_pose(i)
	return sk.global_transform * (head_pose * AnimTuning.FP_EYE_OFFSET)


## Body offset (player space) that puts the eye point at the player's eye. Pure so tests can check it.
## eye: the body's eye point in body space; target: the player's eye in player space.
static func solve_offset(eye: Vector3, target: Vector3) -> Vector3:
	var dy := target.y - eye.y
	var y := clampf(dy, -AnimTuning.FP_MAX_SHIFT_Y, AnimTuning.FP_MAX_SHIFT_Y)
	var left_over := absf(dy - y)
	var back := minf(AnimTuning.FP_BODY_BACK + left_over * AnimTuning.FP_DROP_TO_BACK, AnimTuning.FP_MAX_BACK)
	var x := clampf(target.x - eye.x, -AnimTuning.FP_MAX_SHIFT_X, AnimTuning.FP_MAX_SHIFT_X)
	return Vector3(x, y, target.z - eye.z + back)


func tick(delta: float) -> void:
	if body == null or controller == null:
		return
	var head := head_node()
	var k := clampf(AnimTuning.FP_SMOOTH * delta, 0.0, 1.0)
	if head != null:
		var sk: Skeleton3D = body.get("skeleton")
		var eye_body: Vector3 = sk.get_bone_global_pose(sk.find_bone("Head")) * AnimTuning.FP_EYE_OFFSET
		# The player's eye in the body's parent space (the player, or its BodyRoot under attach_body).
		var parent := body.get_parent() as Node3D
		var target := head.position
		if parent != null and parent != player:
			target = parent.to_local(head.global_position)
		_offset = _offset.lerp(solve_offset(eye_body, target), k)
		body.position = _offset
	if camera_effects:
		_camera_effects(delta, k)


func _camera_effects(delta: float, k: float) -> void:
	var cam := camera_node()
	var head := head_node()
	if cam == null or head == null:
		return
	var st := str(controller.get("state"))
	# Landing dip from the peak fall speed.
	var on_floor := bool(player.call("is_on_floor")) if player.has_method("is_on_floor") else true
	var vy := 0.0
	if "velocity" in player:
		vy = (player.get("velocity") as Vector3).y
	if not on_floor:
		_was_air = true
		_peak_fall = maxf(_peak_fall, -vy)
	elif _was_air:
		_was_air = false
		_dip = minf(_peak_fall * AnimTuning.FP_LAND_DIP, AnimTuning.FP_LAND_DIP_MAX)
		var kick := _fov_kick(cam)
		if kick != null and kick.has_method("apply_land"):
			kick.call("apply_land", _peak_fall)
		_peak_fall = 0.0
	_dip = move_toward(_dip, 0.0, AnimTuning.FP_LAND_RECOVER * _dip * delta + 0.02 * delta)
	# Bob in step with the clip: two vertical bobs and one sideways sway per cycle.
	_bob_amp = lerpf(_bob_amp, float(AnimTuning.FP_BOB.get(st, 0.0)), k)
	var length: float = controller.call("clip_length", st)
	var phase := 0.0
	if length > 0.0:
		phase = float(controller.call("play_position")) / length
	var kick_node := _fov_kick(cam)
	var bob := Vector3(sin(phase * TAU) * _bob_amp * 0.5, 0.0, 0.0)
	if kick_node == null:
		bob.y = -absf(sin(phase * TAU)) * _bob_amp - _dip
	elif kick_node.has_method("set_state_kick") and st in ["sprint", "slide"]:
		kick_node.call("set_state_kick", st, 1.0)
	cam.position += bob - _applied_pos
	_applied_pos = bob
	# Roll on the head (player.gd rolls the camera for wallruns, it never touches head.rotation.z).
	_tilt = lerpf(_tilt, deg_to_rad(float(AnimTuning.FP_TILT.get(st, 0.0))), k)
	head.rotation.z += _tilt - _applied_roll
	_applied_roll = _tilt


func _fov_kick(cam: Camera3D) -> Node:
	for c in cam.get_children():
		if c.has_method("apply_land") and c.has_method("set_state_kick"):
			return c
	return null


## Current camera offsets this node added (for tests and the debug viewer).
func applied_bob() -> Vector3:
	return _applied_pos


func applied_roll() -> float:
	return _applied_roll


func _exit_tree() -> void:
	var cam := camera_node()
	if cam != null and is_instance_valid(cam):
		cam.position -= _applied_pos
	var head := head_node()
	if head != null and is_instance_valid(head):
		head.rotation.z -= _applied_roll
	_applied_pos = Vector3.ZERO
	_applied_roll = 0.0
	if body != null and is_instance_valid(body):
		body.queue_free()
