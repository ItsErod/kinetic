extends StaticBody3D

@export var texture: Texture2D
@export var size: Vector2 = Vector2(1, 1)

func _ready() -> void:
	add_to_group("props")
	
	var mesh = PlaneMesh.new()
	mesh.size = size.x
	mesh.height = size.y
	
	var material = StandardMaterial3D.new()
	material.albedo_texture = texture
	material.cull_mode = StandardMaterial3D.CULL_BACK
	
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	
	add_child(mesh_instance)
