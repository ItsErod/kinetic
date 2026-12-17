## This script creates and configures a 3D hazard strip with customizable dimensions and appearance.
extends Node3D

## Holds the length of the hazard strip.
@export var strip_length: float = 10.0
## Holds the width of the hazard strip.
@export var strip_width: float = 0.5
## Holds the texture scale for the hazard strip's material.
@export var texture_scale: Vector2 = Vector2(1.0, 1.0)

## Stores the MeshInstance3D used to render the hazard strip.
@onready var mesh_instance := MeshInstance3D.new()
## Stores the StandardMaterial3D applied to the hazard strip.
@onready var material := StandardMaterial3D.new()

## Initializes the hazard strip by setting up its mesh and material.
func _ready() -> void:
	# Create the mesh for the hazard strip
	var quad_mesh := PlaneMesh.new()
	quad_mesh.size = Vector2(strip_length, strip_width)
	
	mesh_instance.mesh = quad_mesh
	
	# Set up the material
	material.albedo_color = Color(1.0, 0.25, 0.2)  # Red accent color
	material.specular_shininess_enabled = true
	material.specular = 0.5
	material.metallic = 0.1
	
	# Assign the material to the mesh instance
	mesh_instance.material_override = material
	
	# Add the mesh instance as a child
	add_child(mesh_instance)
	
	# Position the hazard strip in the hub area
	position = Vector3(0.0, -strip_width / 2, 0.0)
	
	# Add this node to the 'hub_hazard_strips' group
	add_to_group("hub_hazard_strips")
