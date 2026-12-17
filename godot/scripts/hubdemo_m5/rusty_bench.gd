extends Node3D

@export var bench_size: Vector3 = Vector3(2, 1, 1)
@export var rust_level: int = 0

@onready var mesh_instance: MeshInstance3D
@onready var static_body: StaticBody3D

func _ready():
	# Create the mesh instance
	mesh_instance = MeshInstance3D.new()
	add_child(mesh_instance)
	
	# Create the static body
	static_body = StaticBody3D.new()
	add_child(static_body)
	
	# Create a box mesh
	var box_mesh = BoxMesh.new()
	box_mesh.size = bench_size
	
	# Assign the mesh to the mesh instance
	mesh_instance.mesh = box_mesh
	
	# Apply rust level effects (simple example: change color)
	var material = StandardMaterial3D.new()
	if rust_level > 0:
		material.albedo_color = Color(0.5, 0.5, 0.5)  # Grey color for rust
	else:
		material.albedo_color = Color(0.8, 0.6, 0.4)  # Brown color for normal wood
	mesh_instance.material_override = material
	
	# Set up the static body's collision shape
	var box_shape = BoxShape3D.new()
	box_shape.size = bench_size
	static_body.shape = box_shape
