extends Node

## BotNavigationTuning.gd
## Provides tunable parameters for bot navigation behaviors.

@export var patrol_speed: float = 5.0
## Holds the speed of bots during chase mode.
@export var chase_speed: float = 7.0
## Holds the detection range for enemies during patrol mode.
@export var detection_range_patrol: float = 20.0
## Holds the detection range for enemies during chase mode.
@export var detection_range_chase: float = 40.0
## Holds the pathfinding accuracy for bots during patrol mode.
@export var pathfinding_accuracy_patrol: int = 10
## Holds the pathfinding accuracy for bots during chase mode.
@export var pathfinding_accuracy_chase: int = 20

## Emitted when a bot's navigation starts.
signal navigation_start(bot_type: String)
## Emitted periodically to update the bot's position in navigation.
signal navigation_update(bot_type: String, position: Vector3)
## Emitted when a bot's navigation ends.
signal navigation_end(bot_type: String)

## Initializes the script by emitting start signals for both patrol and chase modes.
func _ready() -> void:
	emit_signal("navigation_start", "patrol")
	emit_signal("navigation_start", "chase")

## Updates the navigation position for a given bot type.
func update_navigation_position(bot_type: String, new_position: Vector3) -> void:
	# Checks if the bot type is patrol to update its position.
	if bot_type == "patrol":
		emit_signal("navigation_update", bot_type, new_position)
	elif bot_type == "chase":
		emit_signal("navigation_update", bot_type, new_position)

## Ends the navigation for a given bot type.
func end_navigation(bot_type: String) -> void:
	# Checks if the bot type is either patrol or chase to end its navigation.
	if bot_type == "patrol" or bot_type == "chase":
		emit_signal("navigation_end", bot_type)
