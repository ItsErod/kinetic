## Autoload this script as BrokenLightFixture in the project settings.

extends Node3D

@export var light_color: Color = Color(1.0, 0.8, 0.6)
@export var flicker_rate: float = 2.0

@onready var light_mesh_instance: MeshInstance3D = $LightMesh
@onready var light_material: StandardMaterial3D = StandardMaterial3D.new()

func _ready() -> void:
	if light_mesh_instance == null:
		return
	
	light_material.emission_enabled = true
	light_material.emission_color = light_color
	light_mesh_instance.material_override = light_material
	
	start_flicker()

func start_flicker() -> void:
	call_deferred("_update_light_intensity")

func _update_light_intensity() -> void:
	if light_mesh_instance == null or light_material == null:
		return
	
	var intensity = randf() * 0.5 + 0.5
	light_material.emission_strength = intensity
	
	call_deferred("_update_light_intensity", 1.0 / flicker_rate)
