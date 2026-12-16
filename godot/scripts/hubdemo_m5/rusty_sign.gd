## This script sets up a sign with a rusty mesh and area light in a 3D scene.
extends Node3D

## Holds the instance of the sign's mesh.
@onready var sign_mesh_instance: MeshInstance3D = $SignMesh
## Holds the instance of the sign's light.
@onready var sign_light: AreaLight3D = $SignLight

## Initializes the sign by building its mesh and setting up its light.
func _ready() -> void:
	_build_sign_mesh()
	_setup_sign_light()

func _build_sign_mesh() -> void:
	sign_mesh_instance.mesh = _create_rusty_mesh()

func _setup_sign_light() -> void:
	sign_light.light_energy = 10.0
	sign_light.light_color = Color(0.8, 0.6, 0.2)

## Creates and returns an ArrayMesh representing a rusty surface.
func _create_rusty_mesh() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var arrays := []

	var vertices := PackedVector3Array([
		Vector3(-1.0, -1.0, 0.0),
		Vector3(1.0, -1.0, 0.0),
		Vector3(1.0, 1.0, 0.0),
		Vector3(-1.0, 1.0, 0.0)
	])

	var normals := PackedVector3Array([
		Vector3(0.0, 0.0, 1.0),
		Vector3(0.0, 0.0, 1.0),
		Vector3(0.0, 0.0, 1.0),
		Vector3(0.0, 0.0, 1.0)
	])

	var uvs := PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0)
	])

	var indices := PackedInt32Array([0, 1, 2, 0, 2, 3])

	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices

	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
