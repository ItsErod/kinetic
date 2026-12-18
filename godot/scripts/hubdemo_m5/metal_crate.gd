## Autoloaded script for the metal crate in the hub demo.

extends Node3D

@export var crate_color: Color = Color(0.5, 0.5, 0.5)
@export var hole_position: Vector3 = Vector3(0, 0, 0)

func _ready() -> void:
	# Create the metal crate mesh
	var mesh = BoxMesh.new()
	mesh.size = Vector3(2, 1, 1)
	
	var material = StandardMaterial3D.new()
	material.albedo_color = crate_color
	material.metallic = 1.0
	
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	add_child(mesh_instance)
	
	# Create the ammo pickup hole
	var hole_mesh = CylinderMesh.new()
	hole_mesh.radius = 0.1
	hole_mesh.height = 0.2
	
	var hole_material = StandardMaterial3D.new()
	hole_material.albedo_color = Color(0.1, 0.1, 0.1)
	hole_material.metallic = 1.0
	
	var hole_mesh_instance = MeshInstance3D.new()
	hole_mesh_instance.mesh = hole_mesh
	hole_mesh_instance.material_override = hole_material
	hole_mesh_instance.transform.origin = hole_position
	add_child(hole_mesh_instance)
