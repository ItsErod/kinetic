extends Node

## BehaviorTuning class for adjusting bot behavior.
## Exports variables for behavior weights and thresholds.
## Includes signals for behavior changes.

@export var aggression_weight: float = 0.5
@export var patrol_route_variation: int = 3
@export var target_selection_threshold: float = 0.7

signal behavior_changed

func _ready() -> void:
	pass

func set_aggression(weight: float) -> void:
	if weight >= 0.0 and weight <= 1.0:
		aggression_weight = weight
		emit_signal("behavior_changed")

func set_patrol_variation(variation: int) -> void:
	if variation > 0:
		patrol_route_variation = variation
		emit_signal("behavior_changed")

func set_target_selection(threshold: float) -> void:
	if threshold >= 0.0 and threshold <= 1.0:
		target_selection_threshold = threshold
		emit_signal("behavior_changed")
