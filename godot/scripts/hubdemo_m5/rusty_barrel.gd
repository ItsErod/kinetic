## Creates a 3D node representing a cylindrical barrel with customizable properties.
extends Node3D

## Holds the radius of the barrel's top and bottom.
@export var barrel_radius: float = 0.5
## Stores the height of the barrel.
@export var barrel_height: float = 2.0
## Contains the color of the barrel.
@export var barrel_color: Color = Color(0.5, 0.3, 0.2)

## Initializes the barrel by creating and configuring its mesh and material.
func _ready() -> void:
	var mesh_instance := MeshInstance3D.new()
	add_child(mesh_instance)
	
	var cylinder_mesh := CylinderMesh.new()
	cylinder_mesh.radius_top = barrel_radius
	cylinder_mesh.radius_bottom = barrel_radius
	cylinder_mesh.height = barrel_height
	cylinder_mesh.radial_segments = 16
	
	mesh_instance.mesh = cylinder_mesh
	
	var material := StandardMaterial3D.new()
	material.albedo_color = barrel_color
	material.metallic = 0.0
	material.roughness = 0.8
	mesh_instance.material_override = material
