extends StaticBody3D

@export var sign_texture: Texture2D

## Groups for identification
func _ready() -> void:
	add_to_group("sign")
	add_to_group("red")

	# Create a MeshInstance3D for the sign
	var mesh_instance = MeshInstance3D.new()
	add_child(mesh_instance)
	
	# Create a PlaneMesh for the sign
	var plane_mesh = PlaneMesh.new()
	plane_mesh.size = Vector2(2, 1)
	mesh_instance.mesh = plane_mesh
	
	# Create a StandardMaterial3D for the sign
	var material = StandardMaterial3D.new()
	material.albedo_texture = sign_texture
	material.cull_mode = StandardMaterial3D.CULL_BACK
	mesh_instance.material_override = material
	
	# Set the sign's transform
	transform.origin.y = 1.0
