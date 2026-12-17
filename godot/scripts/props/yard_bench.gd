extends StaticBody3D

## Autoload this script as YardBench in the project settings.

@export var position_offset: Vector3 = Vector3.ZERO
@export var rotation_offset: Vector3 = Vector3.ZERO

func _ready() -> void:
	# Load the mesh and material
	var mesh = load("res://models/yard_bench.glb").mesh_instances[0].get_mesh()
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.8, 0.6, 0.5)  # Weathered wood color
	material.metallic = 0.0
	material.roughness = 1.0

	# Create a MeshInstance3D and assign the mesh and material
	var bench_mesh_instance = MeshInstance3D.new()
	bench_mesh_instance.mesh = mesh
	bench_mesh_instance.material_override = material

	# Add the MeshInstance3D to this node
	add_child(bench_mesh_instance)

	# Apply position and rotation offsets
	position += position_offset
	rotation_degrees += rotation_offset

	# Add to the group 'yard_props'
	if not is_in_group("yard_props"):
		add_to_group("yard_props")
