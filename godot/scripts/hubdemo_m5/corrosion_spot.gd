## A Godot Node3D script that creates and configures a spherical mesh with customizable size and color.
extends Node3D

## Holds the radius of the spot light's influence area.
@export var spot_size: float = 1.0
## Stores the color of the spot light.
@export var spot_color: Color = Color(0.6, 0.5, 0.3, 0.8)

## Reference to the MeshInstance3D node used to display the sphere.
@onready var mesh_instance := MeshInstance3D.new()
## Reference to the SphereMesh used for rendering the spot light.
@onready var sphere_mesh := SphereMesh.new()

## Initializes the node by setting up the mesh and material.
func _ready() -> void:
	# Create the sphere mesh
	sphere_mesh.radius = spot_size
	sphere_mesh.radial_segments = 16
	sphere_mesh.ring_segments = 16
	
	# Assign the mesh to the mesh instance
	mesh_instance.mesh = sphere_mesh
	
	# Set the color using a material
	var material := StandardMaterial3D.new()
	material.albedo_color = spot_color
	material.metallic = 0.0
	material.roughness = 0.9
	mesh_instance.material_override = material
	
	# Add the mesh instance as a child
	add_child(mesh_instance)
	
	# Position the node in the scene
	position = Vector3(0.0, 1.0, 0.0)
