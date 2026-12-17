extends StaticBody3D
## Creates a rusty bench prop with mesh and material.

@export var bench_mesh: Mesh
@export var bench_material: Material

func _ready() -> void:
	# Create the bench node
	var bench_node := Node3D.new()
	bench_node.name = "Bench"
	
	# Create mesh instance
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = "Mesh"
	
	# Set mesh and material if provided
	if bench_mesh:
		mesh_instance.mesh = bench_mesh
	if bench_material:
		mesh_instance.material_override = bench_material
	
	# Add mesh instance to bench node
	bench_node.add_child(mesh_instance)
	
	# Add bench node to this node
	add_child(bench_node)
	
	# Set up collision shape
	var collision_shape := CollisionShape3D.new()
	collision_shape.name = "Collision"
	
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.0, 0.5, 1.0)
	collision_shape.shape = shape
	
	bench_node.add_child(collision_shape)
	
	# Add to props group
	add_to_group("props")
	
	# Position the bench slightly above ground
	position.y = 0.25


func _on_player_entered_area(area: Area3D) -> void:
	if area.has_signal("player_entered"):
		area.connect("player_entered", Callable(self, "_on_player_entered"))
	elif area.has_method("player_entered"):
		area.player_entered()


func _on_player_entered() -> void:
	pass
