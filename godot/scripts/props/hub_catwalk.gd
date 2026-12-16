extends StaticBody3D

@export var catwalk_color: Color = Color(0.5, 0.5, 0.5)

func _ready() -> void:
	# Add to group
	add_to_group("hub_catwalks")
	
	# Create a mesh instance for the catwalk
	var mesh_instance := MeshInstance3D.new()
	add_child(mesh_instance)
	
	# Create a box mesh for the catwalk
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(10, 0.5, 2)
	
	# Create a material for the catwalk
	var material := StandardMaterial3D.new()
	material.albedo_color = catwalk_color
	
	# Assign the mesh and material to the mesh instance
	mesh_instance.mesh = box_mesh
	mesh_instance.material_override = material
	
	# Position the catwalk
	transform.origin = Vector3(0, 1.25, 0)
