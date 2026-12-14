## Attach as a child of any bot CharacterBody3D, or add to a group "ai" node.
extends Node3D

@export var obstacle_avoidance: float = 1.0:
	set(value):
		obstacle_avoidance = clampf(value, 0.0, 5.0)

@export var path_speed: float = 5.0:
	set(value):
		path_speed = clampf(value, 0.0, 20.0)

@export var turning_radius: float = 1.5:
	set(value):
		turning_radius = clampf(value, 0.1, 10.0)

@export var waypoint_spacing: float = 2.0:
	set(value):
		waypoint_spacing = clampf(value, 0.5, 10.0)

@export var avoidance_distance: float = 3.0:
	set(value):
		avoidance_distance = clampf(value, 0.5, 15.0)

@export var max_turn_rate: float = 180.0:
	set(value):
		max_turn_rate = clampf(value, 10.0, 720.0)

@export var path_replan_interval: float = 0.5:
	set(value):
		path_replan_interval = clampf(value, 0.1, 5.0)

@export var smoothness: float = 0.5:
	set(value):
		smoothness = clampf(value, 0.0, 1.0)

var _replan_timer: float = 0.0
var _current_speed: float = 0.0
var _current_turn: float = 0.0

func _ready() -> void:
	add_to_group("ai")
	_replan_timer = 0.0
	_current_speed = path_speed
	_current_turn = 0.0

func _process(delta: float) -> void:
	_replan_timer += delta
	if _replan_timer >= path_replan_interval:
		_replan_timer = 0.0
		_replan_path()

	_current_speed = lerpf(_current_speed, path_speed, smoothness * delta * 5.0)
	_current_turn = lerpf(_current_turn, 0.0, smoothness * delta * 3.0)

func _replan_path() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if not player is Node3D:
		return
	var target_pos: Vector3 = (player as Node3D).global_position
	var dist: float = global_position.distance_to(target_pos)
	if dist < avoidance_distance:
		_current_speed = path_speed * obstacle_avoidance * 0.5
	else:
		_current_speed = path_speed * obstacle_avoidance

func get_effective_speed() -> float:
	return _current_speed

func get_effective_turn_rate() -> float:
	return max_turn_rate * (1.0 - smoothness * 0.5)

func get_avoidance_strength() -> float:
	return obstacle_avoidance * avoidance_distance

func reset_tuning() -> void:
	obstacle_avoidance = 1.0
	path_speed = 5.0
	turning_radius = 1.5
	waypoint_spacing = 2.0
	avoidance_distance = 3.0
	max_turn_rate = 180.0
	path_replan_interval = 0.5
	smoothness = 0.5
	_replan_timer = 0.0
	_current_speed = path_speed
	_current_turn = 0.0

func get_tuning_dict() -> Dictionary:
	return {
		"obstacle_avoidance": obstacle_avoidance,
		"path_speed": path_speed,
		"turning_radius": turning_radius,
		"waypoint_spacing": waypoint_spacing,
		"avoidance_distance": avoidance_distance,
		"max_turn_rate": max_turn_rate,
		"path_replan_interval": path_replan_interval,
		"smoothness": smoothness,
	}

func apply_tuning_dict(data: Dictionary) -> void:
	if data.has("obstacle_avoidance"):
		obstacle_avoidance = data["obstacle_avoidance"]
	if data.has("path_speed"):
		path_speed = data["path_speed"]
	if data.has("turning_radius"):
		turning_radius = data["turning_radius"]
	if data.has("waypoint_spacing"):
		waypoint_spacing = data["waypoint_spacing"]
	if data.has("avoidance_distance"):
		avoidance_distance = data["avoidance_distance"]
	if data.has("max_turn_rate"):
		max_turn_rate = data["max_turn_rate"]
	if data.has("path_replan_interval"):
		path_replan_interval = data["path_replan_interval"]
	if data.has("smoothness"):
		smoothness = data["smoothness"]
