extends Node

## BehaviorTuning class for adjusting bot behavior.
## Exports variables for behavior weights and thresholds.
## Includes signals for behavior changes.

@export var aggression_weight: float = 0.5
## Determines how much the bot varies its patrol route.
@export var patrol_route_variation: int = 3
## Threshold for selecting targets based on some criteria.
@export var target_selection_threshold: float = 0.7

## Signal emitted when any behavior parameter changes.
signal behavior_changed

## Initializes the node, currently does nothing.
func _ready() -> void:
	pass

## Sets the aggression weight with validation.
func set_aggression(weight: float) -> void:
	# Ensures the aggression weight stays within a valid range (0 to 1).
	if weight >= 0.0 and weight <= 1.0:
		aggression_weight = weight
		emit_signal("behavior_changed")

## Sets the patrol route variation with validation.
func set_patrol_variation(variation: int) -> void:
	# Prevents setting a non-positive value for patrol route variation, ensuring variability.
	if variation > 0:
		patrol_route_variation = variation
		emit_signal("behavior_changed")

## Sets the target selection threshold with validation.
func set_target_selection(threshold: float) -> void:
	# Limits the target selection threshold to a logical range (0 to 1), avoiding invalid values.
	if threshold >= 0.0 and threshold <= 1.0:
		target_selection_threshold = threshold
		emit_signal("behavior_changed")
