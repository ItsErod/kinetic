## Autoload: DamageVignette (CanvasLayer, layer 6)
extends CanvasLayer

var _rect: ColorRect
var _mat: ShaderMaterial
var _flash: float = 0.0
var _low: bool = false
var _pulse: float = 0.0
var _tween: Tween


func _ready() -> void:
	layer = 6
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rect.visible = false
	add_child(_rect)
	_mat = ShaderMaterial.new()
	_mat.shader = _make_shader()
	_rect.material = _mat
	_mat.set_shader_parameter("strength", 0.0)


func _make_shader() -> Shader:
	var s := Shader.new()
	s.code = "shader_type canvas_item;\n"
	s.code += "uniform float strength : hint_range(0.0, 1.0);\n"
	s.code += "void fragment() {\n"
	s.code += "\tvec2 uv = UV;\n"
	s.code += "\tfloat dx = abs(uv.x - 0.5) * 2.0;\n"
	s.code += "\tfloat dy = abs(uv.y - 0.5) * 2.0;\n"
	s.code += "\tfloat edge = max(dx, dy);\n"
	s.code += "\tfloat vig = smoothstep(0.55, 1.0, edge);\n"
	s.code += "\tvec3 col = vec3(1.0, 0.25, 0.2) * vig * strength;\n"
	s.code += "\tCOLOR = vec4(col, vig * strength);\n"
	s.code += "}\n"
	return s


func flash(strength: float = 0.6) -> void:
	_flash = maxf(strength, 0.0)
	_rect.visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_apply, _flash, 0.0, 0.6)
	_tween.tween_callback(_hide_if_idle)


func set_low_health(on: bool) -> void:
	_low = on
	if not on:
		_pulse = 0.0
		_apply(_flash)
		_hide_if_idle()


func _process(delta: float) -> void:
	if _low:
		_pulse += delta
		var pulse: float = 0.12 + 0.08 * sin(_pulse * 6.0)
		_apply(maxf(_flash, pulse))
		_rect.visible = true
	else:
		_apply(_flash)
		_hide_if_idle()


func _apply(v: float) -> void:
	if _mat != null:
		_mat.set_shader_parameter("strength", v)


func _hide_if_idle() -> void:
	if _rect != null and _flash <= 0.001 and not _low:
		_rect.visible = false
