extends Node3D

## Bot Pathfinding Tuner Helper
## A helper script to assist in tuning bot pathfinding.
## Contains exported vars for pathfinding algorithm, heuristic, and cost factors.
## Signals for when pathfinding parameters are adjusted.
## Groups parameters by bot type.

signal pathfinding_parameters_changed(bot_type: String)

@export var pathfinding_algorithm: String = "AStar"
@export var heuristic: String = "Manhattan"
@export var movement_cost: float = 1.0
@export var obstacle_penalty: float = 5.0
@export var diagonal_movement_cost: float = 1.41421356237

func _ready() -> void:
	pass

func adjust_parameters(bot_type: String) -> void:
	if not has_method("_on_pathfinding_parameters_changed"):
		return
	
	pathfinding_parameters_changed.emit(bot_type)
	
	print("Pathfinding parameters adjusted for bot type: ", bot_type)
