## Autoload or child node: holds bot pathfinding tuning parameters.

class_name PathfindingTuning
extends RefCounted

@export var max_path_length: float = 25.0
@export var obstacle_avoidance: float = 1.0
@export var speed: float = 5.0

func get_max_path_length() -> float:
	return max_path_length

func get_obstacle_avoidance() -> float:
	return obstacle_avoidance

func get_speed() -> float:
	return speed

func set_max_path_length(value: float) -> void:
	max_path_length = value

func set_obstacle_avoidance(value: float) -> void:
	obstacle_avoidance = value

func set_speed(value: float) -> void:
	speed = value

func reset() -> void:
	max_path_length = 25.0
	obstacle_avoidance = 1.0
	speed = 5.0

func clamp_values() -> void:
	max_path_length = clampf(max_path_length, 1.0, 100.0)
	obstacle_avoidance = clampf(obstacle_avoidance, 0.0, 5.0)
	speed = clampf(speed, 0.5, 20.0)

func get_effective_speed() -> float:
	return speed * obstacle_avoidance

func get_effective_path_length() -> float:
	return max_path_length * obstacle_avoidance

func to_dict() -> Dictionary:
	return {
		"max_path_length": max_path_length,
		"obstacle_avoidance": obstacle_avoidance,
		"speed": speed,
	}

func from_dict(data: Dictionary) -> void:
	if data.has("max_path_length"):
		max_path_length = data["max_path_length"]
	if data.has("obstacle_avoidance"):
		obstacle_avoidance = data["obstacle_avoidance"]
	if data.has("speed"):
		speed = data["speed"]
	clamp_values()

func describe() -> String:
	return "max_path=%f, avoidance=%f, speed=%f" % [max_path_length, obstacle_avoidance, speed]
