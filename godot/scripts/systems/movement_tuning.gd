extends Node3D

## Manages player movement settings such as acceleration, deceleration, and max speed.

@export var acceleration: float = 10.0
@export var deceleration: float = 5.0
@export var max_speed: float = 20.0

func _ready() -> void:
	pass

func apply_movement(player: CharacterBody3D, velocity: Vector3, delta: float) -> Vector3:
	var input_direction := Vector3.ZERO
	
	if Input.is_action_pressed("move_forward"):
		input_direction.z -= 1.0
	if Input.is_action_pressed("move_back"):
		input_direction.z += 1.0
	if Input.is_action_pressed("move_left"):
		input_direction.x -= 1.0
	if Input.is_action_pressed("move_right"):
		input_direction.x += 1.0
		
	input_direction = input_direction.normalized()
	
	if input_direction != Vector3.ZERO:
		velocity += input_direction * acceleration * delta
	else:
		velocity = velocity.move_toward(Vector3.ZERO, deceleration * delta)

	velocity = velocity.limit_length(max_speed)
	
	return velocity
