## Autoload this script as HubCeilingFan

extends Node3D

@export var mesh_resource: Resource = null
@export var material_resource: Resource = null
@export var spin_speed: float = 100.0

func _ready() -> void:
	if mesh_resource != null and material_resource != null:
		var mesh_instance = MeshInstance3D.new()
		mesh_instance.mesh = mesh_resource
		var material = StandardMaterial3D.new()
		material.albedo_color = Color(1, 1, 1)
		mesh_instance.material_override = material
		add_child(mesh_instance)
	else:
		print("Mesh or material resource not set.")

func _process(delta: float) -> void:
	for child in get_children():
		if child is MeshInstance3D:
			child.rotation_y += spin_speed * delta
