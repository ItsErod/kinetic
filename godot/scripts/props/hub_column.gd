## Autoload this script as HubColumn

extends StaticBody3D

@export var column_color: Color = Color(0.5, 0.5, 0.5)

func _ready() -> void:
	if not has_method("add_to_group"):
		return
	
	add_to_group("hub_columns")
	
	var mesh := create_column_mesh()
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = mesh
	add_child(mesh_instance)
	
	var material := StandardMaterial3D.new()
	material.albedo_color = column_color
	mesh_instance.material_override = material

func create_column_mesh() -> Mesh:
	var mesh := Mesh.new()
	var surface_tool := SurfaceTool.new()
	
	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	# Define a simple rectangular prism
	var size = Vector3(1, 5, 0.5)
	
	# Bottom face
	surface_tool.add_vertex(Vector3(-size.x/2, -size.y/2, -size.z/2))
	surface_tool.add_vertex(Vector3(size.x/2, -size.y/2, -size.z/2))
	surface_tool.add_vertex(Vector3(size.x/2, -size.y/2, size.z/2))
	surface_tool.add_vertex(Vector3(-size.x/2, -size.y/2, size.z/2))
	
	surface_tool.add_normal(Vector3(0, -1, 0))
	surface_tool.add_uv(Vector2(0, 0))
	surface_tool.add_uv(Vector2(1, 0))
	surface_tool.add_uv(Vector2(1, 1))
	surface_tool.add_uv(Vector2(0, 1))
	
	# Top face
	surface_tool.add_vertex(Vector3(-size.x/2, size.y/2, -size.z/2))
	surface_tool.add_vertex(Vector3(size.x/2, size.y/2, -size.z/2))
	surface_tool.add_vertex(Vector3(size.x/2, size.y/2, size.z/2))
	surface_tool.add_vertex(Vector3(-size.x/2, size.y/2, size.z/2))
	
	surface_tool.add_normal(Vector3(0, 1, 0))
	surface_tool.add_uv(Vector2(0, 0))
	surface_tool.add_uv(Vector2(1, 0))
	surface_tool.add_uv(Vector2(1, 1))
	surface_tool.add_uv(Vector2(0, 1))
	
	# Sides
	var side_faces = [
		[Vector3(-size.x/2, -size.y/2, -size.z/2), Vector3(size.x/2, -size.y/2, -size.z/2), Vector3(size.x/2, size.y/2, -size.z/2), Vector3(-size.x/2, size.y/2, -size.z/2)],
		[Vector3(size.x/2, -size.y/2, -size.z/2), Vector3(size.x/2, size.y/2, -size.z/2), Vector3(size.x/2, size.y/2, size.z/2), Vector3(size.x/2, -size.y/2, size.z/2)],
		[Vector3(size.x/2, -size.y/2, size.z/2), Vector3(size.x/2, size.y/2, size.z/2), Vector3(-size.x/2, size.y/2, size.z/2), Vector3(-size.x/2, -size.y/2, size.z/2)],
		[Vector3(-size.x/2, -size.y/2, size.z/2), Vector3(-size.x/2, size.y/2, size.z/2), Vector3(-size.x/2, size.y/2, -size.z/2), Vector3(-size.x/2, -size.y/2, -size.z/2)],
	]
	
	for face in side_faces:
		var normal = (face[1] - face[0]).cross(face[2] - face[1]).normalized()
		for vertex in face:
			surface_tool.add_vertex(vertex)
			surface_tool.add_normal(normal)
	
	surface_tool.commit(mesh)
	return mesh
