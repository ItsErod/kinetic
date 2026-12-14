## Autoload or child of the player; exposes movement tuning signals and exports.
extends Node

signal gravity_changed(value: float)
signal acceleration_changed(value: float)
signal deceleration_changed(value: float)
signal ground_speed_changed(value: float)
signal air_speed_changed(value: float)
signal jump_height_changed(value: float)
signal air_control_changed(value: float)
signal friction_changed(value: float)
signal air_friction_changed(value: float)
signal max_slope_changed(value: float)
signal wall_jump_changed(value: float)
signal coyote_time_changed(value: float)
signal jump_buffer_changed(value: float)
signal dash_speed_changed(value: float)
signal dash_duration_changed(value: float)
signal sprint_multiplier_changed(value: float)
signal crouch_speed_changed(value: float)
signal air_acceleration_changed(value: float)
signal air_deceleration_changed(value: float)
signal ground_acceleration_changed(value: float)

@export_group("Ground")
@export var gravity: float = -20.0:
	set(v):
		gravity = v
		gravity_changed.emit(gravity)
@export var ground_acceleration: float = 10.0:
	set(v):
		ground_acceleration = v
		ground_acceleration_changed.emit(ground_acceleration)
@export var ground_deceleration: float = 8.0:
	set(v):
		ground_deceleration = v
		deceleration_changed.emit(ground_deceleration)
@export var ground_speed: float = 5.0:
	set(v):
		ground_speed = v
		ground_speed_changed.emit(ground_speed)
@export var friction: float = 5.0:
	set(v):
		friction = v
		friction_changed.emit(friction)
@export var max_slope: float = 45.0:
	set(v):
		max_slope = v
		max_slope_changed.emit(max_slope)

@export_group("Air")
@export var air_acceleration: float = 4.0:
	set(v):
		air_acceleration = v
		air_acceleration_changed.emit(air_acceleration)
@export var air_deceleration: float = 2.0:
	set(v):
		air_deceleration = v
		air_deceleration_changed.emit(air_deceleration)
@export var air_speed: float = 3.0:
	set(v):
		air_speed = v
		air_speed_changed.emit(air_speed)
@export var air_friction: float = 1.0:
	set(v):
		air_friction = v
		air_friction_changed.emit(air_friction)
@export var air_control: float = 0.5:
	set(v):
		air_control = v
		air_control_changed.emit(air_control)

@export_group("Jump")
@export var jump_height: float = 1.5:
	set(v):
		jump_height = v
		jump_height_changed.emit(jump_height)
@export var wall_jump: float = 1.0:
	set(v):
		wall_jump = v
		wall_jump_changed.emit(wall_jump)
@export var coyote_time: float = 0.1:
	set(v):
		coyote_time = v
		coyote_time_changed.emit(coyote_time)
@export var jump_buffer: float = 0.15:
	set(v):
		jump_buffer = v
		jump_buffer_changed.emit(jump_buffer)

@export_group("Dash")
@export var dash_speed: float = 12.0:
	set(v):
		dash_speed = v
		dash_speed_changed.emit(dash_speed)
@export var dash_duration: float = 0.2:
	set(v):
		dash_duration = v
		dash_duration_changed.emit(dash_duration)

@export_group("Sprint")
@export var sprint_multiplier: float = 1.5:
	set(v):
		sprint_multiplier = v
		sprint_multiplier_changed.emit(sprint_multiplier)
@export var crouch_speed: float = 2.5:
	set(v):
		crouch_speed = v
		crouch_speed_changed.emit(crouch_speed)


func _ready() -> void:
	add_to_group("movement_tuning")
