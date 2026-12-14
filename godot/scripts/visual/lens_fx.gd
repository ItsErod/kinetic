extends CanvasLayer

@export var enabled: bool = true
@export var strength: float = 1.0

const SHADER_CODE = """
shader_type canvas_item;

uniform float u_vignette_strength : hint_range(0.0, 1.0) = 0.25;
uniform float u_film_grain_strength : hint_range(0.0, 0.1) = 0.015;
uniform float u_chromatic_aberration : hint_range(0.0, 0.01) = 0.0008;

void fragment() {
	vec2 uv = FRAGCOORD.xy / SCREEN_PIXEL_SIZE.xy;
	
	// Vignette effect
	float vignette_factor = smoothstep(u_vignette_strength, 1.0, length(uv - vec2(0.5)));
	COLOR.rgb *= vignette_factor;
	
	// Film grain effect
	float noise = fract(sin(dot(uv, vec2(12.9898, 78.233))) * 43758.5453);
	COLOR.rgb += (noise - 0.5) * u_film_grain_strength;
	
	// Chromatic aberration effect
	vec2 offset = normalize(uv - vec2(0.5)) * u_chromatic_aberration;
	COLOR.r = textureLod(SCREEN_TEXTURE, uv + offset, 0.0).r;
	COLOR.g = textureLod(SCREEN_TEXTURE, uv, 0.0).g;
	COLOR.b = textureLod(SCREEN_TEXTURE, uv - offset, 0.0).b;
}
"""

func _ready() -> void:
	group_name = "lens_fx"
	z_index = 98
	
	var shader := Shader.new()
	shader.code = SHADER_CODE
	var material := ShaderMaterial.new()
	material.shader = shader
	
	var color_rect := ColorRect.new()
	color_rect.rect_min_size = Vector2i(get_viewport_rect().size)
	color_rect.material_override = material
	add_child(color_rect)
	
	if DisplayServer.get_name() == "headless":
		queue_free()
	
	set_enabled(enabled)

func set_enabled(on: bool) -> void:
	enabled = on
	visible = enabled

func set_strength(f: float) -> void:
	strength = clamp(f, 0.0, 1.0)
	get_node(ColorRect).material_override.set_shader_param("u_vignette_strength", strength * 0.25)
	get_node(ColorRect).material_override.set_shader_param("u_film_grain_strength", strength * 0.015)
	get_node(ColorRect).material_override.set_shader_param("u_chromatic_aberration", strength * 0.0008)
