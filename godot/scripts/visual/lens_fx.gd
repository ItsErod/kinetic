extends CanvasLayer

@export var enabled: bool = true
@export var strength: float = 1.0

const SHADER_CODE = """
shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float u_vignette_strength : hint_range(0.0, 1.0) = 0.25;
uniform float u_film_grain_strength : hint_range(0.0, 0.1) = 0.015;
uniform float u_chromatic_aberration : hint_range(0.0, 0.01) = 0.0008;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 offset = (uv - vec2(0.5)) * u_chromatic_aberration;
	vec3 col;
	col.r = textureLod(screen_tex, uv + offset, 0.0).r;
	col.g = textureLod(screen_tex, uv, 0.0).g;
	col.b = textureLod(screen_tex, uv - offset, 0.0).b;

	float d = length(uv - vec2(0.5));
	col *= 1.0 - smoothstep(0.4, 0.9, d) * u_vignette_strength;

	float noise = fract(sin(dot(uv + vec2(TIME), vec2(12.9898, 78.233))) * 43758.5453);
	col += (noise - 0.5) * u_film_grain_strength;

	COLOR = vec4(col, 1.0);
}
"""

var _rect: ColorRect = null

func _ready() -> void:
	add_to_group("lens_fx")
	layer = 98

	if DisplayServer.get_name() == "headless":
		queue_free()
		return

	var shader := Shader.new()
	shader.code = SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = shader

	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.material = mat
	add_child(_rect)

	set_strength(strength)
	set_enabled(enabled)

func set_enabled(on: bool) -> void:
	enabled = on
	visible = enabled

func set_strength(f: float) -> void:
	strength = clamp(f, 0.0, 1.0)
	if _rect == null or not (_rect.material is ShaderMaterial):
		return
	var mat := _rect.material as ShaderMaterial
	mat.set_shader_parameter("u_vignette_strength", strength * 0.25)
	mat.set_shader_parameter("u_film_grain_strength", strength * 0.015)
	mat.set_shader_parameter("u_chromatic_aberration", strength * 0.0008)
