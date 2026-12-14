## MovementTuning: autoload or child node in group "movement".

class_name MovementTuning
extends Node

@export var acceleration: float = 3.0
@export var deceleration: float = 3.0
@export var max_speed: float = 3.0

func _ready() -> void:
	add_to_group("movement")

func get_acceleration() -> float:
	return acceleration

func get_deceleration() -> float:
	return deceleration

func get_max_speed() -> float:
	return max_speed

func set_acceleration(value: float) -> void:
	acceleration = value

func set_deceleration(value: float) -> void:
	deceleration = value

func set_max_speed(value: float) -> void:
	max_speed = value

func get_player() -> CharacterBody3D:
	var nodes := get_tree().get_nodes_in_group("player")
	if nodes.size() > 0:
		return nodes[0] as CharacterBody3D
	return null

func apply_to_player() -> void:
	var player := get_player()
	if player == null:
		return
	if "acceleration" in player:
		player.set("acceleration", acceleration)
	if "deceleration" in player:
		player.set("deceleration", deceleration)
	if "max_speed" in player:
		player.set("max_speed", max_speed)

func get_tuning_dict() -> Dictionary:
	return {
		"acceleration": acceleration,
		"deceleration": deceleration,
		"max_speed": max_speed,
	}

func reset_to_defaults() -> void:
	acceleration = 3.0
	deceleration = 3.0
	max_speed = 3.0

func _process(_delta: float) -> void:
	pass
