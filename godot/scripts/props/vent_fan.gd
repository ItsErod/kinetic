## Autoload this script as "VentFan" in the project settings.

extends Node3D

@export var fan_color: Color = Color(0.5, 0.5, 0.5)

@onready var fan_mesh_instance: MeshInstance3D = $FanMesh
@onready var fan_material: StandardMaterial3D = StandardMaterial3D.new()

func _ready() -> void:
	if fan_mesh_instance != null:
		fan_mesh_instance.material_override = fan_material
		fan_material.albedo_color = fan_color
		fan_material.metallic = 0.8
		fan_material.roughness = 0.2

func _process(delta: float) -> void:
	rotate_y(deg_to_rad(100 * delta))
