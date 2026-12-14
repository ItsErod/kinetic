extends Node3D

## Schema for player feedback. Exports vars for feedback types. Signals: feedback_schema_updated. Groups: player_feedback.

@export var positive_feedback_color: Color = Color(0.40, 0.62, 0.32) # Muted green accent
@export var negative_feedback_color: Color = Color(1.0, 0.25, 0.25) # Red accent
@export var neutral_feedback_color: Color = Color(0.75, 0.75, 0.75) # Gray

signal feedback_schema_updated

func _ready() -> void:
	add_to_group("player_feedback")
	emit_signal(StringName("feedback_schema_updated"))

func update_feedback_colors(positive: Color, negative: Color, neutral: Color) -> void:
	positive_feedback_color = positive
	negative_feedback_color = negative
	neutral_feedback_color = neutral
	emit_signal(StringName("feedback_schema_updated"))
