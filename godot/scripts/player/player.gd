extends CharacterBody3D
## First person player body. Quake style ground and air movement, with ability scripts
## (mantle, wallrun, slide) that may take over movement for a frame.

const Tuning = preload("res://scripts/tuning.gd")

const ABILITY_PATHS := [
	"res://scripts/player/abilities/mantle.gd",
	"res://scripts/player/abilities/wallrun.gd",
	"res://scripts/player/abilities/slide.gd",
]

var shape_node: CollisionShape3D
var capsule: CapsuleShape3D
var head := Node3D.new()
var camera: Camera3D
var abilities: Array = []

var wish_dir := Vector3.ZERO
var camera_roll := 0.0
var crouched := false
var coyote := 0.0
var jump_buffer := 0.0
var target_eye := Tuning.EYE_STAND
var mouse_sensitivity := Tuning.MOUSE_SENSITIVITY

# Feel: landing dip spring (positive = head lower), fov kick, eye height without dip.
var base_fov := Tuning.BASE_FOV
var land_dip := 0.0
var land_dip_vel := 0.0
var eye_height := Tuning.EYE_STAND
var _fov_written := Tuning.BASE_FOV
var _was_on_floor := true
var _fall_speed := 0.0


func _ready() -> void:
	add_to_group("player")

	capsule = CapsuleShape3D.new()
	capsule.radius = Tuning.RADIUS
	capsule.height = Tuning.STAND_HEIGHT
	shape_node = CollisionShape3D.new()
	shape_node.shape = capsule
	shape_node.position.y = capsule.height / 2.0
	add_child(shape_node)

	head.name = "Head"
	head.position.y = Tuning.EYE_STAND
	add_child(head)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = base_fov
	_fov_written = base_fov
	camera.near = 0.05
	camera.add_to_group("player_camera")
	head.add_child(camera)
	camera.current = true

	var spawns := get_tree().get_nodes_in_group("player_spawn")
	if spawns.size() > 0 and spawns[0] is Node3D:
		global_transform = (spawns[0] as Node3D).global_transform

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	for path in ABILITY_PATHS:
		if ResourceLoader.exists(path):
			var script = load(path)
			if script == null:
				continue
			var ability = script.new()
			if ability == null:
				continue
			if ability is Node:
				add_child(ability)
			abilities.append(ability)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		rotate_y(-motion.relative.x * mouse_sensitivity)
		head.rotation.x = clamp(
			head.rotation.x - motion.relative.y * mouse_sensitivity,
			deg_to_rad(-89.0),
			deg_to_rad(89.0)
		)


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func consume_jump() -> bool:
	if jump_buffer > 0.0:
		jump_buffer = 0.0
		coyote = 0.0
		return true
	return false


func set_crouched(on: bool) -> void:
	crouched = on
	if capsule == null:
		return
	capsule.height = Tuning.CROUCH_HEIGHT if on else Tuning.STAND_HEIGHT
	if shape_node != null:
		shape_node.position.y = capsule.height / 2.0
	target_eye = Tuning.EYE_SLIDE if on else Tuning.EYE_STAND


## Lets a settings menu change the base fov; the sprint kick is added on top.
func set_base_fov(value: float) -> void:
	base_fov = value
	if camera != null:
		camera.fov = value
		_fov_written = value


## Pushes the head down by an amount scaled by the impact speed, then springs back.
func apply_land_dip(fall_speed: float) -> void:
	if fall_speed < Tuning.LAND_DIP_MIN_SPEED:
		return
	var amount: float = min(fall_speed * Tuning.LAND_DIP_SCALE, Tuning.LAND_DIP_MAX)
	# Critically damped spring: an impulse v peaks at v / (k * e), so scale by k * e.
	land_dip_vel += amount * Tuning.LAND_DIP_RETURN * exp(1.0)


func _update_land_dip(delta: float) -> void:
	var k: float = Tuning.LAND_DIP_RETURN
	var accel: float = -k * k * land_dip - 2.0 * k * land_dip_vel
	land_dip_vel += accel * delta
	land_dip += land_dip_vel * delta
	if land_dip > Tuning.LAND_DIP_MAX:
		land_dip = Tuning.LAND_DIP_MAX
		land_dip_vel = min(land_dip_vel, 0.0)
	elif land_dip < 0.0 and land_dip_vel < 0.0 and absf(land_dip) < 0.0005:
		land_dip = 0.0
		land_dip_vel = 0.0


func _update_fov(delta: float) -> void:
	if camera == null:
		return
	# Someone else (settings menu) wrote the fov: adopt it as the new base.
	if absf(camera.fov - _fov_written) > 0.01:
		base_fov = camera.fov
		_fov_written = camera.fov
	var span: float = Tuning.SLIDE_HOP_MAX_SPEED - Tuning.SPRINT_SPEED
	var u := 0.0
	if span > 0.0001:
		u = clampf((horizontal_speed() - Tuning.SPRINT_SPEED) / span, 0.0, 1.0)
	var target_fov: float = base_fov + Tuning.SPRINT_FOV_KICK * u
	var w: float = 1.0 - exp(-Tuning.FOV_SMOOTH * delta)
	camera.fov = lerp(camera.fov, target_fov, w)
	_fov_written = camera.fov


func _physics_process(delta: float) -> void:
	# Timers
	if Input.is_action_just_pressed("jump"):
		jump_buffer = Tuning.JUMP_BUFFER
	jump_buffer = max(jump_buffer - delta, 0.0)
	coyote = max(coyote - delta, 0.0)
	if is_on_floor():
		coyote = Tuning.COYOTE_TIME

	# Wish direction, flat and relative to body yaw
	var input_x := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var input_z := Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	var basis_flat := Basis(Vector3.UP, rotation.y)
	var dir := basis_flat * Vector3(input_x, 0.0, input_z)
	dir.y = 0.0
	wish_dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.ZERO

	var handled := false
	for a in abilities:
		if a != null and a.has_method("physics") and a.physics(self, delta):
			handled = true
			break

	if not handled:
		_normal_move(delta)

	# Landing detection: remember the fall speed while airborne, dip on touchdown.
	var on_floor_now := is_on_floor()
	if on_floor_now and not _was_on_floor:
		apply_land_dip(_fall_speed)
	if not on_floor_now:
		_fall_speed = max(-velocity.y, 0.0)
	_was_on_floor = on_floor_now

	if camera != null:
		camera.rotation.z = lerp(camera.rotation.z, camera_roll, clamp(Tuning.CAMERA_ROLL_RATE * delta, 0.0, 1.0))
	_update_land_dip(delta)
	eye_height = lerp(eye_height, target_eye, clamp(Tuning.EYE_LERP_RATE * delta, 0.0, 1.0))
	head.position.y = eye_height - land_dip
	_update_fov(delta)


func _accelerate(wish_speed: float, accel: float, delta: float) -> void:
	if wish_dir == Vector3.ZERO:
		return
	var horiz := Vector3(velocity.x, 0.0, velocity.z)
	var add_speed := wish_speed - horiz.dot(wish_dir)
	if add_speed <= 0.0:
		return
	var accel_speed: float = min(accel * delta * wish_speed, add_speed)
	velocity += wish_dir * accel_speed


func _normal_move(delta: float) -> void:
	var on_floor := is_on_floor()

	if not on_floor:
		velocity.y -= Tuning.GRAVITY * delta

	var walking := Input.is_action_pressed("walk") or crouched
	var wish_speed: float = Tuning.WALK_SPEED if walking else Tuning.SPRINT_SPEED

	if on_floor:
		var speed := horizontal_speed()
		if speed > 0.0001:
			var drop := speed * Tuning.GROUND_FRICTION * delta
			var keep: float = max(speed - drop, 0.0) / speed
			velocity.x *= keep
			velocity.z *= keep
		_accelerate(wish_speed, Tuning.GROUND_ACCEL, delta)
	else:
		_accelerate(min(wish_speed, 1.5), Tuning.AIR_ACCEL, delta)

	if (on_floor or coyote > 0.0) and consume_jump():
		velocity.y = Tuning.JUMP_SPEED

	if on_floor:
		set_crouched(Input.is_action_pressed("crouch"))

	move_and_slide()
