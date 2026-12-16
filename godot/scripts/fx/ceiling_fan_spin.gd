extends Node3D

## Ceiling Fan Spin Effect
## This script creates a ceiling fan with spinning blades and realistic textures.

@export var motor_sound_path: String = "res://sounds/fan_motor.ogg"
## Path to the 3D model file for the fan's blades.
@export var blade_mesh_path: String = "res://models/hub_ceiling_fan_blades.tres"
## Path to the material file for the fan's blades.
@export var blade_material_path: String = "res://materials/fan_blade_material.tres"

## AudioStreamPlayer node to play the fan motor sound.
@onready var fan_motor_sound := AudioStreamPlayer.new()
## MeshInstance3D node to display the fan's blades.
@onready var blade_mesh_instance := MeshInstance3D.new()

## Initializes the fan by loading resources, setting up the sound and mesh, and starting the animation.
func _ready() -> void:
	# Load resources
	var blade_mesh := ResourceLoader.load(blade_mesh_path) as Mesh
	# Checks if the blade mesh was successfully loaded.
	if blade_mesh == null:
		push_error("Failed to load blade mesh at path: " + blade_mesh_path)
		# Returns early if the blade mesh failed to load, preventing further execution.
		return
	
	# Loads the material file for the fan's blades.
	var blade_material := ResourceLoader.load(blade_material_path) as ShaderMaterial
	# Converts the loaded resource into a ShaderMaterial type.
	if blade_material == null:
		push_error("Failed to load blade material at path: " + blade_material_path)
		return
	
	# Setup fan motor sound
	fan_motor_sound.stream = ResourceLoader.load(motor_sound_path) as AudioStream
	# Checks if the motor sound was successfully loaded.
	if fan_motor_sound.stream == null:
		push_error("Failed to load motor sound at path: " + motor_sound_path)
		# Returns early if the motor sound failed to load, preventing further execution.
		return
	
	add_child(fan_motor_sound)
	
	# Setup blade mesh instance
	blade_mesh_instance.mesh = blade_mesh
	blade_mesh_instance.material_override = blade_material
	add_child(blade_mesh_instance)
	
	# Start the fan motor sound
	fan_motor_sound.play()
	
	# Connect the process callback for spinning animation
	set_process(true)

## Processes each frame to rotate the fan blades.
func _process(delta: float) -> void:
	# Rotate the blades
	blade_mesh_instance.rotation_y += 2.0 * delta  # Adjust speed as needed
