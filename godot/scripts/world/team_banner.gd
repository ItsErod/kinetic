## A Node3D script for a quad mesh with team-based coloring and wave effect.
extends Node3D

## Holds the team color of the node ("red" or "blue").
@export var team: String = "red"
## Stores the size of the quad mesh.
@export var size: Vector2 = Vector2(1.2, 3.0)
## Controls the strength of the wave effect on the mesh.
@export var wave_strength: float = 0.05

## References the MeshInstance3D node in the scene.
@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
## ShaderMaterial instance used to render the mesh with custom shaders.
@onready var material: ShaderMaterial = ShaderMaterial.new()

## Initializes the mesh and material when the node is ready.
func _ready() -> void:
	_setup_mesh()
	_setup_material()
	set_team(team)

## Sets the team color and updates the material accordingly.
func set_team(new_team: String) -> void:
	if new_team == "red" or new_team == "blue":
		team = new_team
		_update_material_color()
	else:
		print("Invalid team color:", new_team)

## Creates and sets up the QuadMesh for the node.
func _setup_mesh() -> void:
	var quad_mesh := QuadMesh.new()
	quad_mesh.size = size
	mesh_instance.mesh = quad_mesh

## Sets up the ShaderMaterial with a custom shader for rendering.
func _setup_material() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;

uniform vec4 team_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform float wave_strength = 0.05;
uniform vec2 size;

void vertex() {
	float time = TIME;
	float wave = sin((VERTEX.x + VERTEX.y) * wave_strength + time) * wave_strength;
	VERTEX.z += wave;
}
"""

	material.shader = shader
	mesh_instance.material_override = material

## Updates the shader parameter for the team color based on the current team.
func _update_material_color() -> void:
	match team:
		"red":
			material.set_shader_parameter("team_color", Color(1.0, 0.0, 0.0, 1.0))
		"blue":
			material.set_shader_parameter("team_color", Color(0.0, 0.0, 1.0, 1.0))
