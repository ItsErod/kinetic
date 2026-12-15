extends Node3D

## Schema for player feedback. Exports vars for feedback types. Signals: feedback_schema_updated. Groups: player_feedback.

@export var positive_feedback_color: Color = Color(0.25, 1.0, 0.25) # Green accent
## Stores the color used for negative feedback, defaulting to red.
@export var negative_feedback_color: Color = Color(1.0, 0.25, 0.25) # Red accent
## Stores the color used for neutral feedback, defaulting to gray.
@export var neutral_feedback_color: Color = Color(0.75, 0.75, 0.75) # Gray

## Signal emitted when the feedback schema is updated.
signal feedback_schema_updated

## Adds the node to the "player_feedback" group and emits the feedback schema updated signal.
func _ready() -> void:
	add_to_group("player_feedback")
	emit_signal(StringName("feedback_schema_updated"))

## Updates the feedback colors and emits the feedback schema updated signal.
func update_feedback_colors(positive: Color, negative: Color, neutral: Color) -> void:
	positive_feedback_color = positive
	negative_feedback_color = negative
	neutral_feedback_color = neutral
	emit_signal(StringName("feedback_schema_updated"))
