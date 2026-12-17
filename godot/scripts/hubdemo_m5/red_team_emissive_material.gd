## Autoload this script in the project settings under "autoload" as "RedTeamEmissiveMaterial".

extends ShaderMaterial

@export var emissive_strength: float = 1.0
@export var color_tint: Color = Color(1.0, 0.25, 0.2)

func _init():
	var shader := Shader.new()
	shader.code = """
shader_type spatial;

uniform float emissive_strength : hint_range(0.0, 10.0) = 1.0;
uniform vec3 color_tint : hint_color = vec3(1.0, 0.25, 0.2);

void fragment() {
	ALBEDO = texture(TEXTURE, UV).rgb;
	EMISSION = ALBEDO * color_tint * emissive_strength;
}
"""
	self.shader = shader
