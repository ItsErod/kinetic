class_name LowHealthPulse
extends ColorRect

var _severity: float = 0.0
var _phase: float = 0.0
var _pulse_material: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pulse_shader := Shader.new()
	pulse_shader.code = """
shader_type canvas_item;
render_mode unshaded;
uniform float strength = 0.0;

void fragment() {
	vec2 edge_distance = abs(UV * 2.0 - 1.0);
	float edge = smoothstep(0.45, 1.0, max(edge_distance.x, edge_distance.y));
	COLOR = vec4(0.85, 0.0, 0.0, edge * strength);
}
"""
	_pulse_material.shader = pulse_shader
	material = _pulse_material
	set_process(false)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_strength()


func update_health(hp: float, max_hp: float) -> void:
	_severity = 0.0
	if is_finite(hp) and is_finite(max_hp) and max_hp > 0.0:
		var ratio: float = clampf(hp / max_hp, 0.0, 1.0)
		_severity = clampf((0.3 - ratio) / 0.3, 0.0, 1.0)
	if _severity == 0.0:
		_phase = 0.0
	set_process(_severity > 0.0)
	_apply_strength()


func _process(delta: float) -> void:
	var frequency: float = 1.2 + 1.8 * _severity
	_phase = fposmod(_phase + delta * frequency * TAU, TAU)
	_apply_strength()


func _apply_strength() -> void:
	var beat: float = pow(0.5 + 0.5 * sin(_phase), 4.0)
	_pulse_material.set_shader_parameter("strength", _severity * (0.2 + 0.35 * beat))
