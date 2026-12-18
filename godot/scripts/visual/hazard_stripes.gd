## This script creates a node with multiple striped patterns using shaders.
extends Node3D

## Holds the frequency of stripes on the pattern.
@export var stripe_frequency: float = 5.0
## Controls the scale of noise applied to the edges of the stripes.
@export var noise_scale: float = 0.1
## Determines the roughness or blend between solid and noisy edges.
@export var roughness: float = 0.7

## Creates a mesh instance with a striped pattern based on given dimensions.
static func make_strip(length: float, width: float) -> MeshInstance3D:
	var quad_mesh := PlaneMesh.new()
	quad_mesh.size = Vector2(length, width)
	
	var material := ShaderMaterial.new()
	var shader_code = """
shader_type spatial;
render_mode blend_mix;

uniform float stripe_frequency : hint_range(0.1, 10.0) = 5.0;
uniform float noise_scale : hint_range(0.01, 1.0) = 0.1;
uniform float roughness : hint_range(0.0, 1.0) = 0.7;

void fragment() {
	float pattern = step(fract(UV.x * stripe_frequency), 0.5);
	float edge_noise = smoothstep(0.4, 0.6, noise(UV * noise_scale));
	float final_color = mix(pattern, edge_noise, roughness);
	ALBEDO = vec3(final_color, final_color, 0.0); // Black and yellow pattern
}
"""
	## Shader object containing the custom shader code.
	var shader := Shader.new()
	shader.code = shader_code
	material.shader = shader
	
	## MeshInstance3D object that will display the striped pattern.
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = quad_mesh
	mesh_instance.material_override = material
	return mesh_instance

## Initializes the scene by creating and positioning multiple striped strips.
func _ready():
	var strip_positions = [
		Vector3(-4, 0.0, 10),
		Vector3(4, 0.0, 10),
		Vector3(0, 0.6, 20),
		Vector3(-4, 0.0, -10),
		Vector3(4, 0.0, -10)
	]
	
	for pos in strip_positions:
		var strip = make_strip(8, 0.5)
		strip.transform.origin = pos
		add_child(strip)
