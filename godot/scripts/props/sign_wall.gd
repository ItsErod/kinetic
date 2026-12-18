extends StaticBody3D
## Creates a wall-mounted sign prop with neutral color and 'signs' group.

@export var sign_mesh: Mesh
@export var sign_material: Material

func _ready() -> void:
	# Create the sign node
	var sign_node := MeshInstance3D.new()
	sign_node.name = "Sign"
	
	# Set mesh and material
	if sign_mesh != null:
		sign_node.mesh = sign_mesh
	else:
		# Create a simple cube mesh if none provided
		var cube_mesh := BoxMesh.new()
		cube_mesh.size = Vector3(0.5, 0.02, 0.3)
		sign_node.mesh = cube_mesh
	
	if sign_material != null:
		sign_node.material_override = sign_material
	else:
		# Default neutral color material
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.7, 0.7, 0.7)
		sign_node.material_override = mat
	
	# Position the sign
	sign_node.position = Vector3(0, 0.5, 0.01)
	
	# Add to scene
	add_child(sign_node)
	
	# Set up collision
	var col_shape := BoxShape3D.new()
	col_shape.size = Vector3(0.5, 0.02, 0.3)
	
	var col := CollisionShape3D.new()
	col.shape = col_shape
	col.position = Vector3(0, 0.5, 0.01)
	
	add_child(col)
	
	# Add to signs group
	add_to_group("signs")
