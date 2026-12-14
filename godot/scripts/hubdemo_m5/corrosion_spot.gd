extends Node3D

@export var spot_size: float = 1.0
@export var spot_color: Color = Color(0.6, 0.5, 0.3, 0.8)

@onready var mesh_instance := MeshInstance3D.new()
@onready var sphere_mesh := SphereMesh.new()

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
