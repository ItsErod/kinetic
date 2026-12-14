## Child of the player (or any node); builds a CanvasLayer speed-lines overlay in code.
extends Node3D

const _SHADER_SRC := "shader_type canvas_item;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 uv = UV;
	vec2 c = uv - 0.5;
	float r = length(c);
	float ang = atan(c.y, c.x);
	float edge = smoothstep(0.18, 0.5, r);
	float lines = 0.0;
	float a1 = ang * 24.0 + TIME * 1.5;
	lines += pow(abs(sin(a1)), 24.0);
	float a2 = ang * 48.0 - TIME * 2.2;
	lines += pow(abs(sin(a2)), 32.0) * 0.6;
	float a3 = ang * 12.0 + TIME * 0.8;
	lines += pow(abs(sin(a3)), 16.0) * 0.4;
	float v = lines * edge * strength;
	vec3 col = vec3(1.0, 0.98, 0.95) * v;
	col += vec3(0.0, 0.0, 0.0) * (1.0 - v);
	COLOR = vec4(col, v);
}"

var _base_fov: float = 75.0
var _fov_kick: float = 0.0
var _smoothed: float = 0.0
var _mat: ShaderMaterial
var _cam: Node3D


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = _SHADER_SRC
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	_mat.set_shader_parameter("strength", 0.0)
	rect.material = _mat
	layer.add_child(rect)
	_cam = get_tree().get_first_node_in_group("player_camera")
	if _cam != null and "fov" in _cam:
		_base_fov = float(_cam.fov)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	var speed: float = 0.0
	if player != null and "velocity" in player:
		var v: Vector3 = player.velocity
		speed = Vector2(v.x, v.z).length()
	var target: float = clampf((speed - 8.0) / 8.0, 0.0, 1.0) * 0.6
	_smoothed = lerpf(_smoothed, target, 1.0 - exp(-8.0 * delta))
	_mat.set_shader_parameter("strength", _smoothed)
	if _cam != null and "fov" in _cam:
		var kick: float = _smoothed / 0.6 * 6.0
		_cam.fov = _base_fov + kick
