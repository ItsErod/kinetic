extends Node3D

## Autoload this script as MetalBox in the project settings.

@onready var metal_box_mesh = MeshInstance3D.new()
@onready var metal_box_material = StandardMaterial3D.new()

func _ready() -> void:
	# Create the metal box mesh
	metal_box_mesh.mesh = create_metal_box_mesh()
	
	# Set the material with metallic texture and slight rust effect
	metal_box_material.metallic = 0.8
	metal_box_material.specular = 0.2
	metal_box_material.albedo_color = Color(0.5, 0.5, 0.5)
	metal_box_mesh.material_override = metal_box_material
	
	# Add the mesh to the scene
	add_child(metal_box_mesh)
	
	# Position the metal box in the hub demo area
	metal_box_mesh.transform.origin = Vector3(0, 1, 0)

func create_metal_box_mesh() -> ArrayMesh:
	var mesh = ArrayMesh.new()
	
	# Define the vertices, normals, and UVs for a simple box
	var vertices = [
		Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1),
		Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)
	]
	
	var normals = [
		Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1), Vector3(0, 0, -1),
		Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1), Vector3(0, 0, 1),
		Vector3(-1, 0, 0), Vector3(-1, 0, 0), Vector3(-1, 0, 0), Vector3(-1, 0, 0),
		Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 0),
		Vector3(0, -1, 0), Vector3(0, -1, 0), Vector3(0, -1, 0), Vector3(0, -1, 0),
		Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0)
	]
	
	var uvs = [
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1),
		Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)
	]
	
	var faces = [
		[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4],
		[1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]
	]
	
	var arrays = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	
	for face in faces:
		var indices = []
		for i in range(4):
			indices.append(face[i])
			indices.append(face[(i + 1) % 4])
			indices.append(face[(i + 2) % 4])
		
		arrays[Mesh.ARRAY_INDEX] += indices
	
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
