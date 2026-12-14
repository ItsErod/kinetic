extends Node

@export var stiffness: float = 220.0
@export var damping: float = 26.0

@onready var camera = get_parent()

var target_rotation := Vector3.ZERO
var current_rotation := Vector3.ZERO

func _ready() -> void:
	if camera == null or not camera.is_class("Camera3D"):
		queue_free()
		return

func punch(pitch_deg: float = 0.6, roll_deg: float = 0.2) -> void:
	target_rotation.x += deg_to_rad(pitch_deg)
	target_rotation.z += deg_to_rad(roll_deg)

func _process(delta: float) -> void:
	if camera == null or not camera.is_class("Camera3D"):
		queue_free()
		return

	var spring_force := (target_rotation - current_rotation) * stiffness
	var damper_force := current_rotation * damping
	current_rotation += (spring_force - damper_force) * delta

	camera.rotation += current_rotation
