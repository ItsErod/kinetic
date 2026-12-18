## Autoload this script as EmissiveMaterial in the project settings.

extends Node3D

@export var emissive_color: Color = Color(1.0, 0.25, 0.2)
@export var intensity: float = 1.0

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var static_body: StaticBody3D = $StaticBody3D
@onready var area: Area3D = $Area3D

func _ready() -> void:
	if mesh_instance.is_valid():
		var material = StandardMaterial3D.new()
		material.emission_color = emissive_color
		material.emission_strength = intensity
		material.features |= StandardMaterial3D.FEATURE_EMISSION
		mesh_instance.material_override = material

	add_to_group("AmbientProps")
	add_to_group("StaticProps")
