## Child node: call WetSurfaceMaterial.make() to get a ShaderMaterial.
class_name WetSurfaceMaterial
extends RefCounted

static func make(base_albedo: Color = Color(0.2, 0.2, 0.2), wetness: float = 0.6) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = _shader_code()
	mat.shader = sh
	mat.set_shader_parameter("base_albedo", base_albedo)
	mat.set_shader_parameter("wetness", wetness)
	mat.set_shader_parameter("puddle_mask", _make_noise())
	return mat

static func set_wetness(mat: ShaderMaterial, f: float) -> void:
	if mat and mat.shader:
		mat.set_shader_parameter("wetness", f)

static func _make_noise() -> NoiseTexture2D:
	var n := NoiseTexture2D.new()
	n.noise = FastNoiseLite.new()
	n.noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	n.noise.frequency = 0.08
	n.noise.seamless = true
	n.width = 512
	n.height = 512
	n.update()
	return n

static func _shader_code() -> String:
	return """
shader_type spatial;
render_mode unshaded;

uniform vec4 base_albedo : source_color = vec4(0.2, 0.2, 0.2, 1.0);
uniform float wetness = 0.6;
uniform sampler2D puddle_mask : filter_nearest, repeat_enable;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 wpos = VERTEX.xz;
	float mask = texture(puddle_mask, wpos * 0.01).r;
	float is_wet = step(0.55, mask) * wetness;
	vec3 albedo = base_albedo.rgb * mix(1.0, 0.65, is_wet);
	float rough = mix(0.55, 0.03, is_wet);

	vec2 cell = floor(wpos / 1.2);
	float phase = hash21(cell);
	float t = fract(TIME * 0.5 + phase);
	float ring = smoothstep(0.0, 0.1, t) * (1.0 - smoothstep(0.8, 1.0, t));
	vec2 local = wpos - (cell + 0.5) * 1.2;
	float dist = length(local);
	float ripple = ring * smoothstep(0.6, 0.0, abs(dist - t * 0.6));
	vec3 nrm = vec3(0.0, 0.0, 1.0);
	nrm.x += ripple * 0.1 * sign(local.x);
	nrm.y += ripple * 0.1 * sign(local.y);
	nrm = normalize(nrm);

	ALBEDO = albedo;
	ROUGHNESS = rough;
	NORMAL = nrm;
}
"""
