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
	camera.fov = 95.0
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
		rotate_y(-motion.relative.x * Tuning.MOUSE_SENSITIVITY)
		head.rotation.x = clamp(
			head.rotation.x - motion.relative.y * Tuning.MOUSE_SENSITIVITY,
			deg_to_rad(-89.0),
			deg_to_rad(89.0)
		)
	elif event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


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

	if camera != null:
		camera.rotation.z = lerp(camera.rotation.z, camera_roll, clamp(10.0 * delta, 0.0, 1.0))
	head.position.y = lerp(head.position.y, target_eye, clamp(10.0 * delta, 0.0, 1.0))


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
