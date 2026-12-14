## Autoload or child node: pure logic, no scene wiring needed.
class_name MomentumChainTracker
extends RefCounted

const CHAIN_WINDOW: float = 0.9
const CHAIN_STEP: float = 0.6
const CHAIN_MAX_BONUS: float = 6.0
const DECAY_PER_SEC: float = 3.0
const FLOOR_SPEED_THRESHOLD: float = 2.0

var _chain_length: int = 0
var _bonus: float = 0.0
var _last_move_kind: String = ""
var _time_since_move: float = 0.0
var _is_moving: bool = false


func start_move(kind: String) -> void:
	_last_move_kind = kind
	_is_moving = true
	_time_since_move = 0.0
	_chain_length += 1
	_bonus = minf(_bonus + CHAIN_STEP, CHAIN_MAX_BONUS)


func update(delta: float, speed: float, on_floor: bool) -> float:
	if _is_moving:
		_time_since_move += delta
		if _time_since_move > CHAIN_WINDOW:
			_is_moving = false
			_chain_length = 0
			_bonus = 0.0
	else:
		_time_since_move += delta
		if on_floor and speed < FLOOR_SPEED_THRESHOLD:
			_bonus = maxf(_bonus - DECAY_PER_SEC * delta, 0.0)
			if _bonus <= 0.0:
				_chain_length = 0
	return _bonus


func reset() -> void:
	_chain_length = 0
	_bonus = 0.0
	_last_move_kind = ""
	_time_since_move = 0.0
	_is_moving = false


func chain_length() -> int:
	return _chain_length


func last_move() -> String:
	return _last_move_kind
