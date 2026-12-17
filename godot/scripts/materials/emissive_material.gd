extends ShaderMaterial

func _init():
	var shader := Shader.new()
	shader.code = """
shader_type spatial;

uniform vec3 emissive_color : hint_color = vec3(1.0, 0.25, 0.2); // Red accent
uniform float emissive_strength : hint_range(0.0, 10.0) = 2.0;

void fragment() {
	ALBEDO = vec3(1.0);
	EMISSION = emissive_color * emissive_strength;
}
"""
	self.shader = shader
