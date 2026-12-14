## Autoload or child of a bot AI node. Plans parkour paths for bots.
extends Node

signal movement_started(bot: Node, path: Array)
signal movement_ended(bot: Node, success: bool)

@export var max_jump_height: float = 2.0
@export var max_jump_distance: float = 6.0
@export var move_speed: float = 8.0
@export var gravity: float = -20.0
@export var max_segments: int = 12
@export var min_segment_length: float = 1.0
@export var max_segment_length: float = 8.0
@export var waypoint_tolerance: float = 0.5
@export var plan_interval: float = 0.5

var _current_path: Array = []
var _is_planning: bool = false
var _last_plan_time: float = 0.0
var _target: Vector3 = Vector3.ZERO
var _start: Vector3 = Vector3.ZERO
var _timer: float = 0.0

func _ready() -> void:
	_current_path.clear()
	_is_planning = false
	_last_plan_time = 0.0
	_timer = 0.0

func _process(delta: float) -> void:
	_timer += delta
	if _timer >= plan_interval:
		_timer = 0.0
		if _is_planning:
			_finish_planning()

func plan_parkour_path(from_pos: Vector3, to_pos: Vector3) -> Array:
	_start = from_pos
	_target = to_pos
	_current_path.clear()
	_current_path.append(from_pos)
	_is_planning = true
	_timer = 0.0
	var path := _generate_path(from_pos, to_pos)
	_current_path = path
	_is_planning = false
	if path.size() > 1:
		movement_started.emit(self, path)
	return path

func _generate_path(from: Vector3, to: Vector3) -> Array:
	var path: Array = [from]
	var current := from
	var remaining := to - current
	var dist := remaining.length()
	if dist < waypoint_tolerance:
		path.append(to)
		return path
	var dir := remaining.normalized()
	var segments := 0
	while current.distance_to(to) > waypoint_tolerance and segments < max_segments:
		var step_len: float = clampf(current.distance_to(to), min_segment_length, max_segment_length)
		var next := current + dir * step_len
		if next.distance_to(to) < step_len:
			next = to
		var jump_needed := next.y - current.y
		if jump_needed > max_jump_height:
			var flat_next := current + dir * step_len
			flat_next.y = current.y
			path.append(flat_next)
			current = flat_next
		elif jump_needed < -max_jump_height:
			var flat_next := current + dir * step_len
			flat_next.y = current.y
			path.append(flat_next)
			current = flat_next
		else:
			path.append(next)
			current = next
		segments += 1
	path.append(to)
	return path

func _finish_planning() -> void:
	_is_planning = false
	if _current_path.size() > 1:
		movement_ended.emit(self, true)

func get_current_path() -> Array:
	return _current_path

func is_planning() -> bool:
	return _is_planning

func clear_path() -> void:
	_current_path.clear()
	_is_planning = false
	_timer = 0.0

func get_path_length() -> float:
	if _current_path.size() < 2:
		return 0.0
	var total: float = 0.0
	for i in range(_current_path.size() - 1):
		total += _current_path[i].distance_to(_current_path[i + 1])
	return total

func get_path_duration() -> float:
	var len := get_path_length()
	if move_speed <= 0.0:
		return 0.0
	return len / move_speed

func interpolate_path(t: float) -> Vector3:
	if _current_path.size() == 0:
		return Vector3.ZERO
	if _current_path.size() == 1:
		return _current_path[0]
	var total_len := get_path_length()
	if total_len <= 0.0:
		return _current_path[0]
	var target_dist: float = clampf(t, 0.0, 1.0) * total_len
	var acc: float = 0.0
	for i in range(_current_path.size() - 1):
		var seg_len: float = _current_path[i].distance_to(_current_path[i + 1])
		if acc + seg_len >= target_dist:
			var local_t: float = (target_dist - acc) / seg_len
			return _current_path[i].lerp(_current_path[i + 1], local_t)
		acc += seg_len
	return _current_path[_current_path.size() - 1]
