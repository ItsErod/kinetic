## Attach as a child of a Camera3D; it reads the player in group "player".
class_name CameraFovKick
extends Node

@export var base_fov: float = 85.0
@export var sprint_kick: float = 6.0
@export var slide_kick: float = 9.0
@export var land_dip: float = 0.04
@export var bob_amount: float = 0.03
@export var bob_speed: float = 9.0
@export var smoothing: float = 10.0

var _cam: Camera3D
var _player: CharacterBody3D
var _fov: float = 85.0
var _kick: float = 0.0
var _dip: float = 0.0
var _bob_phase: float = 0.0
var _tuning: Dictionary = {}

func _ready() -> void:
	_cam = get_parent() as Camera3D
	if _cam == null:
		return
	_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	_fov = base_fov
	_cam.fov = _fov

func set_state_kick(name: String, amount: float) -> void:
	match name:
		"sprint":
			_kick = sprint_kick * amount
		"slide":
			_kick = slide_kick * amount
		_:
			_kick = amount

func apply_land(impact_speed: float) -> void:
	_dip = land_dip * impact_speed

func get_tuning() -> Dictionary:
	return _tuning

func set_tuning(d: Dictionary) -> void:
	_tuning = d
	if "base_fov" in d:
		base_fov = float(d["base_fov"])
	if "sprint_kick" in d:
		sprint_kick = float(d["sprint_kick"])
	if "slide_kick" in d:
		slide_kick = float(d["slide_kick"])
	if "land_dip" in d:
		land_dip = float(d["land_dip"])
	if "bob_amount" in d:
		bob_amount = float(d["bob_amount"])
	if "bob_speed" in d:
		bob_speed = float(d["bob_speed"])
	if "smoothing" in d:
		smoothing = float(d["smoothing"])

func _process(delta: float) -> void:
	if _cam == null:
		return
	var vel: Vector3 = Vector3.ZERO
	if _player != null and "velocity" in _player:
		vel = _player.get("velocity") as Vector3
	var speed: float = vel.length()
	var moving: bool = speed > 0.5
	var t: float = delta * smoothing
	_kick = lerp(_kick, 0.0, t)
	_dip = lerp(_dip, 0.0, t)
	if moving:
		_bob_phase += delta * bob_speed
	var bob_y: float = sin(_bob_phase) * bob_amount * (1.0 if moving else 0.0)
	var target_fov: float = base_fov + _kick - _dip * 100.0
	_fov = lerp(_fov, target_fov, t)
	_cam.fov = _fov
	_cam.position.y = bob_y
