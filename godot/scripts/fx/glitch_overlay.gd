## Wire as a child of the player Camera3D (or any CanvasLayer parent); call play(duration, strength) on glitch events.
extends CanvasLayer

var _rect: ColorRect
var _mat: ShaderMaterial
var _timer: float = 0.0
var _duration: float = 0.0
var _strength: float = 0.0
var _playing: bool = false
var _motion_reduced: bool = false

func _ready() -> void:
	layer = 100
	visible = false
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
	_check_motion_reduction()

func _check_motion_reduction() -> void:
	_motion_reduced = false
	var nodes := get_tree().get_nodes_in_group("settings_store")
	for n in nodes:
		if n.has_method("get_setting"):
			var v = n.get_setting("motion_reduction")
			if v is bool:
				_motion_reduced = v
				break
		elif "motion_reduction" in n:
			var v = n.get("motion_reduction")
			if v is bool:
				_motion_reduced = v
				break

func play(duration := 1.0, strength := 0.5) -> void:
	_check_motion_reduction()
	if _motion_reduced:
		strength = minf(strength, 0.1)
		duration = minf(duration, 0.3)
	_duration = maxf(duration, 0.0)
	_strength = clampf(strength, 0.0, 1.0)
	if _duration <= 0.0 or _strength <= 0.0:
		_hide()
		return
	_playing = true
	_timer = _duration
	visible = true
	_rect.visible = true
	_mat.set_shader_parameter("strength", _strength)
	_mat.set_shader_parameter("time", 0.0)

func _process(delta: float) -> void:
	if not _playing:
		return
	_timer -= delta
	if _timer <= 0.0:
		_hide()
		return
	var t: float = _duration - _timer
	_mat.set_shader_parameter("time", t)
	var fade: float = 1.0
	if t < 0.15:
		fade = t / 0.15
	elif _timer < 0.15:
		fade = _timer / 0.15
	_mat.set_shader_parameter("strength", _strength * fade)

func _hide() -> void:
	_playing = false
	visible = false
	_rect.visible = false
	_mat.set_shader_parameter("strength", 0.0)

func _make_shader() -> Shader:
	var s := Shader.new()
	s.code = _shader_code()
	return s

func _shader_code() -> String:
	var lines: Array[String] = []
	lines.append("shader_type canvas_item;")
	lines.append("uniform float strength : hint_range(0.0, 1.0) = 0.0;")
	lines.append("uniform float time : hint_range(0.0, 10.0) = 0.0;")
	lines.append("")
	lines.append("float hash21(vec2 p) {")
	lines.append("    p = fract(p * vec2(123.345, 456.678));")
	lines.append("    p += dot(p, p + 45.321);")
	lines.append("    return fract(p.x * p.y);")
	lines.append("}")
	lines.append("")
	lines.append("void fragment() {")
	lines.append("    vec4 col = texture(TEXTURE, UV);")
	lines.append("    if (strength <= 0.001) {")
	lines.append("        COLOR = col;")
	lines.append("        return;")
	lines.append("    }")
	lines.append("    vec2 uv = UV;")
	lines.append("    float scan = sin(uv.y * 120.0 + time * 20.0) * 0.002 * strength;")
	lines.append("    uv.x += scan;")
	lines.append("    float tear = step(0.98, hash21(vec2(floor(uv.y * 40.0), floor(time * 10.0))));")
	lines.append("    uv.x += tear * 0.02 * strength * sin(time * 30.0);")
	lines.append("    float noise = hash21(uv * 200.0 + time) * 0.05 * strength;")
	lines.append("    col.rgb += noise - 0.025 * strength;")
	lines.append("    COLOR = col;")
	lines.append("}")
	var out := ""
	for i in range(lines.size()):
		if i > 0:
			out += "\n"
		out += lines[i]
	return out
