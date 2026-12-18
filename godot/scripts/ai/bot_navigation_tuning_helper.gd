## Child of a bot or a tuning node; use get_tree().get_first_node_in_group("bot_nav_tuning") to find it.
extends Node3D

signal nav_repath_requested(bot: Node3D, reason: String)
signal nav_stuck_detected(bot: Node3D, position: Vector3)
signal nav_speed_changed(bot: Node3D, old_speed: float, new_speed: float)
signal nav_target_reached(bot: Node3D, target: Vector3)

@export var max_speed: float = 8.0
@export var acceleration: float = 12.0
@export var avoidance_radius: float = 1.5
@export var repath_interval: float = 2.0
@export var stuck_threshold: float = 0.5
@export var stuck_time: float = 3.0
@export var target_tolerance: float = 0.8
@export var waypoint_spacing: float = 4.0
@export var max_repath_attempts: int = 5

var _repath_timer: float = 0.0
var _stuck_timer: float = 0.0
var _last_position: Vector3 = Vector3.ZERO
var _repath_count: int = 0
var _is_stuck: bool = false
var _current_target: Vector3 = Vector3.ZERO
var _tuning_group: String = "bot_nav_tuning"

func _ready() -> void:
	add_to_group(_tuning_group)
	_register_actions()
	_repath_timer = 0.0
	_stuck_timer = 0.0
	_last_position = global_position
	_repath_count = 0
	_is_stuck = false
	_current_target = Vector3.ZERO

func _process(delta: float) -> void:
	_repath_timer += delta
	_stuck_timer += delta
	_check_stuck(delta)
	_check_repath()
	_check_target_reached()

func _register_actions() -> void:
	if not InputMap.has_action("bot_nav_debug"):
		InputMap.add_action("bot_nav_debug")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F8
		InputMap.action_add_event("bot_nav_debug", ev)

func _check_stuck(delta: float) -> void:
	var dist: float = global_position.distance_to(_last_position)
	if dist < stuck_threshold:
		_stuck_timer += delta
		if _stuck_timer >= stuck_time and not _is_stuck:
			_is_stuck = true
			_stuck_timer = 0.0
			nav_stuck_detected.emit(self, global_position)
			_request_repath("stuck")
	else:
		_stuck_timer = 0.0
		if _is_stuck:
			_is_stuck = false
	_last_position = global_position

func _check_repath() -> void:
	if _repath_timer >= repath_interval:
		_repath_timer = 0.0
		_request_repath("interval")

func _check_target_reached() -> void:
	if _current_target != Vector3.ZERO:
		var dist: float = global_position.distance_to(_current_target)
		if dist < target_tolerance:
			nav_target_reached.emit(self, _current_target)
			_current_target = Vector3.ZERO

func _request_repath(reason: String) -> void:
	if _repath_count >= max_repath_attempts:
		return
	_repath_count += 1
	nav_repath_requested.emit(self, reason)

func set_target(pos: Vector3) -> void:
	_current_target = pos
	_repath_count = 0
	_is_stuck = false
	_stuck_timer = 0.0

func set_speed(new_speed: float) -> void:
	var old: float = max_speed
	max_speed = new_speed
	nav_speed_changed.emit(self, old, new_speed)

func reset_tuning() -> void:
	max_speed = 8.0
	acceleration = 12.0
	avoidance_radius = 1.5
	repath_interval = 2.0
	stuck_threshold = 0.5
	stuck_time = 3.0
	target_tolerance = 0.8
	waypoint_spacing = 4.0
	max_repath_attempts = 5
	_repath_count = 0
	_is_stuck = false
	_stuck_timer = 0.0
	_repath_timer = 0.0

func get_tuning_summary() -> String:
	return "speed=%f accel=%f avoid=%f repath=%f stuck=%f/%f tol=%f wp=%f max=%d" % [
		max_speed, acceleration, avoidance_radius, repath_interval,
		stuck_threshold, stuck_time, target_tolerance, waypoint_spacing, max_repath_attempts
	]
