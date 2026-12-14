extends Node

## BotNavigationTuning.gd
## Provides tunable parameters for bot navigation behaviors.

@export var patrol_speed: float = 5.0
@export var chase_speed: float = 7.0
@export var detection_range_patrol: float = 20.0
@export var detection_range_chase: float = 40.0
@export var pathfinding_accuracy_patrol: int = 10
@export var pathfinding_accuracy_chase: int = 20

signal navigation_start(bot_type: String)
signal navigation_update(bot_type: String, position: Vector3)
signal navigation_end(bot_type: String)

func _ready() -> void:
	emit_signal("navigation_start", "patrol")
	emit_signal("navigation_start", "chase")

func update_navigation_position(bot_type: String, new_position: Vector3) -> void:
	if bot_type == "patrol":
		emit_signal("navigation_update", bot_type, new_position)
	elif bot_type == "chase":
		emit_signal("navigation_update", bot_type, new_position)

func end_navigation(bot_type: String) -> void:
	if bot_type == "patrol" or bot_type == "chase":
		emit_signal("navigation_end", bot_type)
