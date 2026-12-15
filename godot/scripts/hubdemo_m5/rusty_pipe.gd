## Autoload this script as RustyPipe in the project settings.

extends Node3D

@export var pipe_mesh: MeshInstance3D
@export var pipe_material: StandardMaterial3D

func _ready() -> void:
	# Create the mesh instance
	var mesh_instance = MeshInstance3D.new()
	add_child(mesh_instance)
	
	# Create a cylinder mesh
	var cylinder_mesh = CylinderMesh.new()
	cylinder_mesh.radius_top = 0.1
	cylinder_mesh.radius_bottom = 0.1
	cylinder_mesh.height = 2.0
	cylinder_mesh.radial_segments = 32
	
	# Assign the mesh to the mesh instance
	mesh_instance.mesh = cylinder_mesh
	
	# Create and assign the material
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.5, 0.4, 0.3)  # Dull brown
	material.metallic = 0.0
	material.specular = 0.1
	material.roughness = 0.8
	
	# Assign the material to the mesh instance
	mesh_instance.material_override = material
