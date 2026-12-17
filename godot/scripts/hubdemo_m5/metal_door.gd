## Autoload this script as MetalDoor in the project settings.

extends Node3D

@export var door_color: Color = Color(0.5, 0.5, 0.5)
@export var handle_position: Vector3 = Vector3(0, 1, 0)

@onready var door_mesh_instance: MeshInstance3D = $MeshInstance
@onready var handle_mesh_instance: MeshInstance3D = $Handle/MeshInstance
@onready var door_sound: AudioStreamPlayer3D = $AudioStreamPlayer

func _ready():
	# Ensure input actions are registered
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.action_has_event("fire", ev):
		InputMap.action_add_event("fire", ev)
	
	# Set up the door and handle
	if door_mesh_instance.is_valid():
		door_mesh_instance.material_override.albedo_color = door_color
	
	if handle_mesh_instance.is_valid():
		handle_mesh_instance.global_transform.origin += handle_position

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if handle_mesh_instance.is_valid() and handle_mesh_instance.global_transform.origin.distance_to(event.position) < 0.5:
			open_door()

func open_door():
	door_sound.play()
	# Add any additional logic for opening the door, e.g., animation
