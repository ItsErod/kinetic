## A node that renders a customizable line pattern in 3D space using shaders.
extends Node3D

## Holds the width of the line to be rendered.
@export var line_width: float = 0.1
## Stores the color of the line.
@export var line_color: Color = Color(0.85, 0.85, 0.85, 0.5)
## Defines the distance from the center where the line starts.
@export var line_distance: float = 10.0
## Sets the length of the line pattern.
@export var line_pattern_length: int = 10
## Determines the period of the pattern.
@export var pattern_period: float = 2.0

## References the MeshInstance3D node for rendering.
@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
## Creates and holds the ShaderMaterial used for rendering.
@onready var material: ShaderMaterial = Material.new()

## Initializes the material and sets up the shader with necessary parameters.
func _ready() -> void:
	if not has_node("MeshInstance3D"):
		return
	
	mesh_instance.material_override = material
	
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
uniform vec4 line_color : hint_color = vec4(0.85, 0.85, 0.85, 0.5);
uniform float line_width = 0.1;
uniform float line_distance = 10.0;
uniform int line_pattern_length = 10;
uniform float pattern_period = 2.0;

void fragment() {
	float distance_from_center = length(UV - vec2(0.5));
	
	if (distance_from_center < line_width) {
		float pattern_position = mod(distance_from_center * pattern_period, line_pattern_length);
		if (pattern_position > 1.0 && pattern_position < 2.0) {
			discard;
		}
		ALBEDO = line_color.rgb;
		ALPHA = line_color.a;
	} else {
		discard;
	}
}
"""
	material.shader = shader
	material.set_shader_param("line_color", line_color)
	material.set_shader_param("line_width", line_width)
	material.set_shader_param("line_distance", line_distance)
	material.set_shader_param("line_pattern_length", line_pattern_length)
	material.set_shader_param("pattern_period", pattern_period)

func _process(delta: float) -> void:
	pass
