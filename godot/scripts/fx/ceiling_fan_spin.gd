extends Node3D

## Ceiling Fan Spin Effect
## This script creates a ceiling fan with spinning blades and realistic textures.

@export var motor_sound_path: String = "res://sounds/fan_motor.ogg"
@export var blade_mesh_path: String = "res://models/hub_ceiling_fan_blades.tres"
@export var blade_material_path: String = "res://materials/fan_blade_material.tres"

@onready var fan_motor_sound := AudioStreamPlayer.new()
@onready var blade_mesh_instance := MeshInstance3D.new()

func _ready() -> void:
	# Load resources
	var blade_mesh := ResourceLoader.load(blade_mesh_path) as Mesh
	if blade_mesh == null:
		push_error("Failed to load blade mesh at path: " + blade_mesh_path)
		return
	
	var blade_material := ResourceLoader.load(blade_material_path) as ShaderMaterial
	if blade_material == null:
		push_error("Failed to load blade material at path: " + blade_material_path)
		return
	
	# Setup fan motor sound
	fan_motor_sound.stream = ResourceLoader.load(motor_sound_path) as AudioStream
	if fan_motor_sound.stream == null:
		push_error("Failed to load motor sound at path: " + motor_sound_path)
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

func _process(delta: float) -> void:
	# Rotate the blades
	blade_mesh_instance.rotation_y += 2.0 * delta  # Adjust speed as needed
