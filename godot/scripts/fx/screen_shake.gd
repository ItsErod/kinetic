## Autoload: add as a singleton (e.g. "ScreenShake") in Project Settings.
class_name ScreenShake
extends Node

@export var decay: float = 1.6
@export var max_offset: Vector3 = Vector3(0.15, 0.12, 0.0)
@export var max_rotation: float = 2.5

var trauma: float = 0.0
var _noise: FastNoiseLite
var _camera: Camera3D
var _rest_rot: Vector3
var _time: float = 0.0

func _ready() -> void:
	add_to_group("screen_shake")
	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0
	_noise.seed = 1337
	_time = 0.0
	_camera = null
	_rest_rot = Vector3.ZERO

func _process(delta: float) -> void:
	_time += delta
	trauma = maxf(0.0, trauma - decay * delta)
	if _camera == null:
		_camera = _find_camera()
	if _camera == null:
		return
	if trauma <= 0.001:
		_camera.offset = Vector3.ZERO
		_camera.rotation = _rest_rot
		return
	var s: float = trauma * trauma
	var n1: float = _noise.get_noise_2d(_time * 1.7, 0.0)
	var n2: float = _noise.get_noise_2d(_time * 1.7, 100.0)
	var n3: float = _noise.get_noise_2d(_time * 1.7, 200.0)
	_camera.offset = Vector3(n1 * max_offset.x * s, n2 * max_offset.y * s, n3 * max_offset.z * s)
	_camera.rotation = _rest_rot + Vector3(n1 * max_rotation * s, n2 * max_rotation * s, n3 * max_rotation * s) * (1.0 / 57.2957795)

func _find_camera() -> Camera3D:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		_rest_rot = cam.rotation
		return cam
	return null

func add_trauma(amount: float) -> void:
	trauma = minf(1.0, trauma + amount)

func shake_explosion(distance: float) -> void:
	var falloff: float = clampf(1.0 - distance / 20.0, 0.0, 1.0)
	add_trauma(0.8 * falloff)

func shake_hit(amount: float) -> void:
	add_trauma(amount)

func is_shaking() -> bool:
	return trauma > 0.001
