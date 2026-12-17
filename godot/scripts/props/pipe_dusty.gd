extends StaticBody3D
## Creates a dusty pipe prop with mesh and material.

func _ready() -> void:
	# Create the pipe mesh instance
	var mesh_instance := MeshInstance3D.new()
	
	# Create a simple pipe shape using BoxMesh
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.5, 2.0, 0.5)
	mesh_instance.mesh = box_mesh
	
	# Create a basic material
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.3, 0.25, 0.2)
	material.roughness = 0.8
	material.metallic = 0.2
	mesh_instance.material_override = material
	
	# Add to scene tree
	add_child(mesh_instance)
	
	# Set up collision shape
	var col_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.5, 2.0, 0.5)
	col_shape.shape = box_shape
	add_child(col_shape)
	
	# Add to props group
	add_to_group("props")
