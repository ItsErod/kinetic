## Autoload this script as "RedTeamBarricadeProp"

extends Node3D

@export var size: Vector3 = Vector3(2, 1, 0.5)
@export var health: int = 100

func _ready() -> void:
	var static_body: StaticBody3D = StaticBody3D.new()
	var mesh_instance: MeshInstance3D = MeshInstance3D.new()
	var box_mesh: BoxMesh = BoxMesh.new()

	add_child(static_body)
	static_body.add_child(mesh_instance)

	box_mesh.size = size
	mesh_instance.mesh = box_mesh

	# Set up collision shape
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	static_body.shape = shape

	# Set up visual material
	var red_material: StandardMaterial3D = StandardMaterial3D.new()
	red_material.albedo_color = Color(1.0, 0.25, 0.2)
	mesh_instance.material_override = red_material
