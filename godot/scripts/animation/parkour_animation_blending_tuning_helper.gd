extends Node3D

## Helper script for tuning parkour animation blending.
## Contains signals for blend events, exported vars for blend weights,
## and groups for different parkour actions.

signal blend_start(action: String)
## Emitted when a blend ends for a specific action.
signal blend_end(action: String)

## Blend weight for the run animation.
@export var run_blend_weight: float = 0.5
## Blend weight for the jump animation.
@export var jump_blend_weight: float = 0.5
## Blend weight for the wall run animation.
@export var wall_run_blend_weight: float = 0.5

## Initializes the node by adding it to a group and connecting signals if possible.
func _ready() -> void:
	# Add the node to a specific group for easy access
	add_to_group("parkour_actions")

	# Connect signals if needed
	var hub_builder := get_tree().get_first_node_in_group("hub_builder")
	# Checks if the hub_builder node exists and has the method to connect signals.
	if hub_builder != null && hub_builder.has_method("connect_parkour_signals"):
		hub_builder.connect_parkour_signals(self)


## Starts the blend for a given action by emitting the blend_start signal.
func start_blend(action: String) -> void:
	emit_signal("blend_start", action)


## Ends the blend for a given action by emitting the blend_end signal.
func end_blend(action: String) -> void:
	emit_signal("blend_end", action)


## Processes the logic for updating blend weights based on input conditions.
func _process(delta: float) -> void:
	# Example logic for blending weights based on some conditions
	if Input.is_action_pressed("move_forward"):
		run_blend_weight += delta * 0.1
	else:
		run_blend_weight -= delta * 0.1

	run_blend_weight = clamp(run_blend_weight, 0.0, 1.0)
