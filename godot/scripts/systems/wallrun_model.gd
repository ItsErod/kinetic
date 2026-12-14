## Wall run state model. Pure logic, no scene nodes. Instantiate and call try_attach/update/detach.
class_name WallrunModel
extends RefCounted

const MAX_TIME: float = 2.0
const MIN_SPEED: float = 6.0
const GRAVITY_MIN: float = 0.1
const GRAVITY_MAX: float = 0.6
const RAMP_TIME: float = 2.0
const TILT_DEG: float = 12.0

var _attached: bool = false
var _time: float = 0.0
var _wall_normal: Vector3 = Vector3.ZERO
var _side_sign: float = 1.0
var _forward: Vector3 = Vector3.ZERO


func try_attach(speed_along_wall: float, wall_normal: Vector3) -> bool:
	if speed_along_wall < MIN_SPEED:
		return false
	_attached = true
	_time = 0.0
	_wall_normal = wall_normal.normalized()
	_side_sign = 1.0 if _wall_normal.x >= 0.0 else -1.0
	return true


func update(delta: float) -> float:
	if not _attached:
		return 1.0
	_time += delta
	if _time >= MAX_TIME:
		_attached = false
		return 1.0
	var t: float = clampf(_time / RAMP_TIME, 0.0, 1.0)
	return GRAVITY_MIN + (GRAVITY_MAX - GRAVITY_MIN) * t


func time_left() -> float:
	if not _attached:
		return 0.0
	return maxf(MAX_TIME - _time, 0.0)


func detach() -> Vector3:
	var push: Vector3 = _wall_normal * 4.0
	if _forward != Vector3.ZERO:
		push += _forward.normalized() * 3.0
	_attached = false
	_time = 0.0
	return push


func tilt_degrees() -> float:
	if not _attached:
		return 0.0
	return TILT_DEG * _side_sign


func is_attached() -> bool:
	return _attached


func set_forward(forward: Vector3) -> void:
	_forward = forward.normalized()
