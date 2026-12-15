## A node representing a TV wall with a frame and screen.
extends Node3D

## Holds the size of the TV.
@export var size: Vector2 = Vector2(1.0, 0.5)

## Initializes the TV by building its components and adding it to a group.
func _ready() -> void:
	build(size)
	add_to_group("wall_tv")

## Builds the TV's frame and screen based on the given size.
func build(size: Vector2) -> void:
	# Create the frame box
	var frame := MeshInstance3D.new()
	frame.mesh = create_frame_mesh(size)
	frame.material_override = create_frame_material()
	add_child(frame)
	
	# Create the screen quad
	var screen := MeshInstance3D.new()
	screen.mesh = create_screen_quad_mesh(size)
	screen.material_override = create_screen_material()
	add_child(screen)

## Creates a mesh for the TV's frame.
func create_frame_mesh(size: Vector2) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var vertices := PackedVector3Array([
		Vector3(-size.x / 2, -size.y / 2, 0),
		Vector3(size.x / 2, -size.y / 2, 0),
		Vector3(size.x / 2, size.y / 2, 0),
		Vector3(-size.x / 2, size.y / 2, 0)
	])
	var normals := PackedVector3Array([Vector3(0, 0, 1)])
	var uvs := PackedVector2Array([
		Vector2(0, 0),
		Vector2(1, 0),
		Vector2(1, 1),
		Vector2(0, 1)
	])
	var indices := PackedInt32Array([0, 1, 2, 2, 3, 0])
	
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## Creates a material for the TV's frame.
func create_frame_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader_code = """
shader_type spatial;
render_mode unshaded;

void fragment() {
	ALBEDO = Color(0.06, 0.07, 0.09);
}
"""
	return material

## Creates a mesh for the TV's screen quad.
func create_screen_quad_mesh(size: Vector2) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var vertices := PackedVector3Array([
		Vector3(-size.x / 2 + 0.01, -size.y / 2 + 0.01, 0.01),
		Vector3(size.x / 2 - 0.01, -size.y / 2 + 0.01, 0.01),
		Vector3(size.x / 2 - 0.01, size.y / 2 - 0.01, 0.01),
		Vector3(-size.x / 2 + 0.01, size.y / 2 - 0.01, 0.01)
	])
	var normals := PackedVector3Array([Vector3(0, 0, 1)])
	var uvs := PackedVector2Array([
		Vector2(0, 0),
		Vector2(1, 0),
		Vector2(1, 1),
		Vector2(0, 1)
	])
	var indices := PackedInt32Array([0, 1, 2, 2, 3, 0])
	
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## Creates a material for the TV's screen.
func create_screen_material() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader_code = """
shader_type spatial;

uniform float time : hint_range(0, 100) = 0.0;
uniform vec4 static_color : hint_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform vec4 ticker_color : hint_color = vec4(0.5, 0.5, 0.5, 1.0);

void fragment() {
	vec2 uv = FRAGCOORD.xy / SCREEN_PIXEL_SIZE;
	float static_intensity = sin(uv.x * 10.0 + time) * 0.05 + 0.05;
	ALBEDO = mix(static_color.rgb, ticker_color.rgb, step(0.8, uv.y));
	EMISSION = ALBEDO * 0.1;
}
"""
	
	var shader_params := {}
	shader_params["time"] = get_tree().delta_time
	material.set_shader_params(shader_params)
	
	return material
