extends Node3D

## Bot Pathfinding Tuner Helper
## A helper script to assist in tuning bot pathfinding.
## Contains exported vars for pathfinding algorithm, heuristic, and cost factors.
## Signals for when pathfinding parameters are adjusted.
## Groups parameters by bot type.

signal pathfinding_parameters_changed(bot_type: String)

## Holds the name of the pathfinding algorithm used, default is A*.
@export var pathfinding_algorithm: String = "AStar"
## Stores the heuristic method used in pathfinding, default is Manhattan.
@export var heuristic: String = "Manhattan"
## Represents the cost of moving to an adjacent node, default is 1.0.
@export var movement_cost: float = 1.0
## Penalty applied to nodes obstructed by obstacles, default is 5.0.
@export var obstacle_penalty: float = 5.0
## Cost for moving diagonally across nodes, default is approximately the square root of 2.
@export var diagonal_movement_cost: float = 1.41421356237

func _ready() -> void:
	pass

## Adjusts pathfinding parameters and emits a signal if the method exists.
func adjust_parameters(bot_type: String) -> void:
	if not has_method("_on_pathfinding_parameters_changed"):
		return
	
	pathfinding_parameters_changed.emit(bot_type)
	
	print("Pathfinding parameters adjusted for bot type: ", bot_type)
