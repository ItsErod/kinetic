## Sets up a shader material for emissive lighting on nodes in the 'red_team' group.
extends Node

## Holds the color used for emissive lighting.
@export var emissive_color: Color = Color(1.0, 0.25, 0.2)
## Controls the strength of the glow effect.
@export var glow_strength: float = 0.5

## Initializes the shader material and applies it to relevant nodes.
func _ready() -> void:
	var material := ShaderMaterial.new()
	
	# Create a new Shader instance
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode unshaded;

uniform vec3 emissive_color : hint_color = vec3(1.0, 0.25, 0.2);
uniform float glow_strength : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	ALBEDO = vec3(0.0);
	EMISSION = emissive_color * glow_strength;
}
"""
	material.shader = shader
	
	# Apply the material to all nodes with the 'red_team' group
	## Retrieves all nodes in the 'red_team' group.
	var red_team_nodes = get_tree().get_nodes_in_group("red_team")
	for node in red_team_nodes:
		if node is MeshInstance3D and "material_override" in node:
			node.material_override = material
	
	# Add this material to the 'red_team_emissive' group
	add_to_group("red_team_emissive")
