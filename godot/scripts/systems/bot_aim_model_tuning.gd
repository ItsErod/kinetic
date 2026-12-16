extends Node3D

## Bot Aim Model Tuning
## Contains exported vars for aim accuracy, reaction time, and target priority.
## Groups settings by difficulty level. Includes a function to simulate aim.

@export var aim_accuracy_easy := 0.85
## Holds the reaction time for easy difficulty.
@export var reaction_time_easy := 1.5
## Holds the target priority for easy difficulty.
@export var target_priority_easy := 1.0

## Holds the aim accuracy for medium difficulty.
@export var aim_accuracy_medium := 0.75
## Holds the reaction time for medium difficulty.
@export var reaction_time_medium := 1.0
## Holds the target priority for medium difficulty.
@export var target_priority_medium := 1.5

## Holds the aim accuracy for hard difficulty.
@export var aim_accuracy_hard := 0.65
## Holds the reaction time for hard difficulty.
@export var reaction_time_hard := 0.5
## Holds the target priority for hard difficulty.
@export var target_priority_hard := 2.0

## Enumerates different difficulty levels for bot aiming.
enum Difficulty { EASY, MEDIUM, HARD }

## Emitted when the aim simulation is complete, passing the result as a parameter.
signal aim_simulation_complete(result: bool)

## Initializes the node, registers input actions, and connects signals.
func _ready() -> void:
	# Register input actions if not already registered
	if not InputMap.has_action("bot_aim"):
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F8
		InputMap.add_action("bot_aim")
		InputMap.action_add_event("bot_aim", ev)
	
	# Connect the signal to handle aim simulation complete
	var bot_aim_node = get_tree().get_first_node_in_group("bot_aim")
	if bot_aim_node != null and bot_aim_node.has_method("connect"):
		bot_aim_node.connect("aim_simulation_complete", Callable(self, "_on_aim_simulation_complete"))

## Simulates the bot's aim based on the given difficulty level.
func simulate_aim(difficulty: Difficulty) -> void:
	var accuracy := 0.0
	var reaction_time := 0.0
	var priority := 0.0
	
	match difficulty:
		Difficulty.EASY:
			accuracy = aim_accuracy_easy
			reaction_time = reaction_time_easy
			priority = target_priority_easy
		Difficulty.MEDIUM:
			accuracy = aim_accuracy_medium
			reaction_time = reaction_time_medium
			priority = target_priority_medium
		Difficulty.HARD:
			accuracy = aim_accuracy_hard
			reaction_time = reaction_time_hard
			priority = target_priority_hard

	# Simulate aim based on parameters
	var result = randf() < accuracy
	emit_signal("aim_simulation_complete", result)

## Handles the completion of the aim simulation, printing the result.
func _on_aim_simulation_complete(result: bool) -> void:
	print("Aim simulation completed with result: ", result)
