## Child of a MeshInstance3D or any Node3D; call TriplanarMaterial.make() / make_plain() to build materials.
class_name TriplanarMaterial
extends RefCounted

const _SHADER_SRC := """
shader_type spatial;
render_mode blend_mix, depth_op_opaque, cull_back, unshaded;

uniform sampler2D albedo_tex : filter_linear_mipmap;
uniform sampler2D normal_tex : filter_linear_mipmap;
uniform sampler2D rough_tex : filter_linear_mipmap;
uniform sampler2D edge_tex : filter_linear_mipmap;
uniform sampler2D grime_tex : filter_linear_mipmap;
uniform float uv_scale : hint_range(0.0, 10.0) = 0.5;
uniform float wear : hint_range(0.0, 1.0) = 0.3;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

vec3 triplanar(sampler2D tex, vec3 pos, vec3 nrm, float scale) {
	vec3 p = pos * scale;
	vec3 a = texture(tex, p.yz).rgb;
	vec3 b = texture(tex, p.xz).rgb;
	vec3 c = texture(tex, p.xy).rgb;
	vec3 w = abs(nrm);
	w = w / (w.x + w.y + w.z + 1e-5);
	return a * w.x + b * w.y + c * w.z;
}

void vertex() {
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 nrm = normalize(NORMAL);

	vec3 alb = triplanar(albedo_tex, wp, nrm, uv_scale);
	vec3 nrm2 = triplanar(normal_tex, wp, nrm, uv_scale);
	nrm2 = normalize(nrm2 * 2.0 - 1.0);
	vec3 rgh = triplanar(rough_tex, wp, nrm, uv_scale);

	vec3 edge = triplanar(edge_tex, wp, nrm, uv_scale);
	vec3 grime = triplanar(grime_tex, wp, nrm, uv_scale);
	float mask = clamp((edge.r + grime.r) * 0.5, 0.0, 1.0) * wear;

	ALBEDO = alb * tint.rgb * (1.0 - mask * 0.5);
	NORMAL = nrm2;
	ROUGHNESS = clamp(rgh.r + mask * 0.3, 0.0, 1.0);
	METALLIC = 0.0;
}
"""

static func make(albedo: Texture2D, normal: Texture2D, rough: Texture2D, uv_scale: float = 0.5, wear: float = 0.3, tint: Color = Color.WHITE) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _build_shader()
	mat.set_shader_parameter("albedo_tex", albedo if albedo != null else _fallback_albedo())
	mat.set_shader_parameter("normal_tex", normal if normal != null else _fallback_normal())
	mat.set_shader_parameter("rough_tex", rough if rough != null else _fallback_rough())
	mat.set_shader_parameter("edge_tex", _fallback_noise())
	mat.set_shader_parameter("grime_tex", _fallback_noise())
	mat.set_shader_parameter("uv_scale", uv_scale)
	mat.set_shader_parameter("wear", wear)
	mat.set_shader_parameter("tint", tint)
	return mat


static func make_plain(color: Color, rough: float = 0.6, metal: float = 0.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _build_shader()
	mat.set_shader_parameter("albedo_tex", _fallback_albedo())
	mat.set_shader_parameter("normal_tex", _fallback_normal())
	mat.set_shader_parameter("rough_tex", _fallback_rough())
	mat.set_shader_parameter("edge_tex", _fallback_noise())
	mat.set_shader_parameter("grime_tex", _fallback_noise())
	mat.set_shader_parameter("uv_scale", 0.5)
	mat.set_shader_parameter("wear", 0.0)
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("rough_override", rough)
	mat.set_shader_parameter("metal_override", metal)
	return mat


static func _build_shader() -> Shader:
	var sh := Shader.new()
	sh.code = _SHADER_SRC
	return sh


static func _fallback_albedo() -> ImageTexture:
	var img := Image.create(1, 1, false, Image.FORMAT_RGB8)
	img.set_pixel(0, 0, Color(0.5, 0.5, 0.5, 1.0))
	return ImageTexture.create_from_image(img)


static func _fallback_normal() -> ImageTexture:
	var img := Image.create(1, 1, false, Image.FORMAT_RGB8)
	img.set_pixel(0, 0, Color(0.5, 0.5, 1.0, 1.0))
	return ImageTexture.create_from_image(img)


static func _fallback_rough() -> ImageTexture:
	var img := Image.create(1, 1, false, Image.FORMAT_RGB8)
	img.set_pixel(0, 0, Color(0.7, 0.7, 0.7, 1.0))
	return ImageTexture.create_from_image(img)


static func _fallback_noise() -> ImageTexture:
	var img := Image.create(1, 1, false, Image.FORMAT_RGB8)
	img.set_pixel(0, 0, Color(0.0, 0.0, 0.0, 1.0))
	return ImageTexture.create_from_image(img)
