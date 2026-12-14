extends Node3D

## Helper script for tuning parkour animation blending.
## Contains signals for blend events, exported vars for blend weights,
## and groups for different parkour actions.

signal blend_start(action: String)
signal blend_end(action: String)

@export var run_blend_weight: float = 0.5
@export var jump_blend_weight: float = 0.5
@export var wall_run_blend_weight: float = 0.5

func _ready() -> void:
	# Add the node to a specific group for easy access
	add_to_group("parkour_actions")

	# Connect signals if needed
	var hub_builder := get_tree().get_first_node_in_group("hub_builder")
	if hub_builder != null && hub_builder.has_method("connect_parkour_signals"):
		hub_builder.connect_parkour_signals(self)


func start_blend(action: String) -> void:
	emit_signal("blend_start", action)


func end_blend(action: String) -> void:
	emit_signal("blend_end", action)


func _process(delta: float) -> void:
	# Example logic for blending weights based on some conditions
	if Input.is_action_pressed("move_forward"):
		run_blend_weight += delta * 0.1
	else:
		run_blend_weight -= delta * 0.1

	run_blend_weight = clamp(run_blend_weight, 0.0, 1.0)
