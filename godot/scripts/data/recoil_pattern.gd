## Wire as a Resource asset (save as .tres) or instantiate in code; no autoload needed.
class_name RecoilPattern
extends Resource

@export var vertical_kick: float = 0.8
@export var horizontal_kick: float = 0.3
@export var kick_variance: float = 0.15
@export var recovery_speed: float = 2.0
@export var ramp_per_shot: float = 0.05
@export var max_ramp: float = 1.5
@export var seed_value: int = 1337

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _ramp: float = 0.0
var _current: Vector2 = Vector2.ZERO


func reset() -> void:
	_ramp = 0.0
	_current = Vector2.ZERO


func next_kick(shot_index: int) -> Vector2:
	_ramp = minf(_ramp + ramp_per_shot, max_ramp)
	_rng.seed = seed_value + shot_index
	var v := vertical_kick + _rng.randf_range(-kick_variance, kick_variance)
	var s := _rng.randf_range(-1.0, 1.0)
	var h := horizontal_kick * s * s * s
	var kick := Vector2(h, v) * (1.0 + _ramp)
	_current += kick
	return kick


func recover(delta: float, current: Vector2) -> Vector2:
	var target := Vector2.ZERO
	var step := recovery_speed * delta
	var diff := current - target
	if diff.length() <= step:
		_current = target
	else:
		_current = current - diff.normalized() * step
	return _current


func preview_points(count: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var saved_ramp := _ramp
	var saved_current := _current
	_ramp = 0.0
	_current = Vector2.ZERO
	for i in range(count):
		var k := next_kick(i)
		pts.append(_current)
	_ramp = saved_ramp
	_current = saved_current
	return pts
