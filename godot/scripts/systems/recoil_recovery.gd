## Recoil recovery model. Pure logic, no scene nodes.
## Wire as: var recoil := RecoilRecovery.new()  (or preload and instantiate)

class_name RecoilRecovery
extends RefCounted

const RECOVERY_TIME: float = 0.25
const BASE_SPREAD: float = 0.4
const SPEED_SPREAD: float = 0.05
const SPEED_SPREAD_CAP: float = 1.0
const ADS_FACTOR: float = 0.5

var _pitch: float = 0.0
var _yaw: float = 0.0


func add_shot(pitch: float, yaw: float) -> void:
	_pitch += pitch
	_yaw += yaw


func update(delta: float) -> void:
	if delta <= 0.0:
		return
	var factor: float = exp(-delta / RECOVERY_TIME)
	_pitch *= factor
	_yaw *= factor
	if absf(_pitch) < 0.001:
		_pitch = 0.0
	if absf(_yaw) < 0.001:
		_yaw = 0.0


func get_pitch() -> float:
	return _pitch


func get_yaw() -> float:
	return _yaw


func reset() -> void:
	_pitch = 0.0
	_yaw = 0.0


func spread(speed: float, ads: bool) -> float:
	var s: float = BASE_SPREAD + minf(speed, SPEED_SPREAD_CAP) * SPEED_SPREAD
	if ads:
		s *= ADS_FACTOR
	return s
