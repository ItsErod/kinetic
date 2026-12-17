## This script manages camera rotation dynamics with spring and damper effects.
extends Node

## Holds the stiffness value for the spring force calculation.
@export var stiffness: float = 220.0
## Holds the damping value for the damper force calculation.
@export var damping: float = 26.0

## References the parent node which should be a Camera3D.
@onready var camera = get_parent()

## Stores the target rotation vector for the camera.
var target_rotation := Vector3.ZERO
## Stores the current rotation vector of the camera.
var current_rotation := Vector3.ZERO

## Initializes the script, checks if the parent is a valid Camera3D.
func _ready() -> void:
	# Checks if the parent node is a valid Camera3D before proceeding.
	if camera == null or not camera.is_class("Camera3D"):
		queue_free()
		return

## Adjusts the target rotation based on pitch and roll angles in degrees.
func punch(pitch_deg: float = 0.6, roll_deg: float = 0.2) -> void:
	target_rotation.x += deg_to_rad(pitch_deg)
	target_rotation.z += deg_to_rad(roll_deg)

## Processes physics updates to smoothly transition the camera's rotation.
func _process(delta: float) -> void:
	# Ensures the camera reference is still valid during processing.
	if camera == null or not camera.is_class("Camera3D"):
		queue_free()
		return

	# Calculates the force exerted by the spring based on the difference between target and current rotations.
	var spring_force := (target_rotation - current_rotation) * stiffness
	# Calculates the force exerted by the damper based on the current rotation speed.
	var damper_force := current_rotation * damping
	current_rotation += (spring_force - damper_force) * delta

	camera.rotation += current_rotation
