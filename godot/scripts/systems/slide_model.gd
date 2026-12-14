## Slide state model. Pure logic, no scene nodes. Instantiate and call begin/update.
class_name SlideModel
extends RefCounted

signal finished

const MAX_TIME := 1.1
const FRICTION := 4.0
const BOOST := 1.5
const MIN_SPEED := 3.0

var _active := false
var _speed := 0.0
var _time := 0.0
var _downhill := 0.0


func begin(entry_speed: float, downhill: float = 0.0) -> void:
	_active = true
	_speed = entry_speed
	_downhill = downhill
	_time = 0.0


func update(delta: float) -> float:
	if not _active:
		return 0.0
	_time += delta
	_speed += _downhill * delta
	_speed -= FRICTION * delta
	_speed = maxf(_speed, 0.0)
	if _speed < MIN_SPEED or _time > MAX_TIME:
		_active = false
		finished.emit()
	return _speed


func is_active() -> bool:
	return _active


func cancel_by_jump() -> float:
	if not _active:
		return 0.0
	_active = false
	finished.emit()
	return _speed
