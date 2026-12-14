extends Node3D

## PlayerFeedbackUITuning.gd - A tuning script for player feedback UI.
## Contains signals for feedback display. Exports feedback duration, opacity, and color variables.
## Groups feedback settings by feedback type. Includes 5 feedback profiles.

@export var FEEDBACK_DURATION_DEFAULT: float = 1.0
@export var FEEDBACK_OPACITY_DEFAULT: float = 0.8
@export var FEEDBACK_COLOR_DEFAULT: Color = Color(1.0, 0.25, 0.2) # Red accent

signal feedback_display(type: String, message: String)

enum FeedbackType {
	POSITIVE,
	NEGATIVE,
	NEUTRAL,
	WARNING,
	INFORMATION
}

var feedback_profiles: Dictionary[FeedbackType, Dictionary] = {}

func _ready() -> void:
	# Initialize feedback profiles
	feedback_profiles[FeedbackType.POSITIVE] = {
		"duration": FEEDBACK_DURATION_DEFAULT,
		"opacity": FEEDBACK_OPACITY_DEFAULT,
		"color": Color(0.25, 0.75, 0.25) # Green
	}
	
	feedback_profiles[FeedbackType.NEGATIVE] = {
		"duration": FEEDBACK_DURATION_DEFAULT,
		"opacity": FEEDBACK_OPACITY_DEFAULT,
		"color": Color(1.0, 0.25, 0.2) # Red
	}
	
	feedback_profiles[FeedbackType.NEUTRAL] = {
		"duration": FEEDBACK_DURATION_DEFAULT,
		"opacity": FEEDBACK_OPACITY_DEFAULT,
		"color": Color(1.0, 1.0, 1.0) # White
	}
	
	feedback_profiles[FeedbackType.WARNING] = {
		"duration": FEEDBACK_DURATION_DEFAULT,
		"opacity": FEEDBACK_OPACITY_DEFAULT,
		"color": Color(1.0, 0.84, 0.0) # Yellow
	}
	
	feedback_profiles[FeedbackType.INFORMATION] = {
		"duration": FEEDBACK_DURATION_DEFAULT,
		"opacity": FEEDBACK_OPACITY_DEFAULT,
		"color": Color(0.25, 0.55, 1.0) # Blue accent
	}

func display_feedback(type: FeedbackType, message: String) -> void:
	if type in feedback_profiles:
		var profile = feedback_profiles[type]
		emit_signal("feedback_display", type, message)
	else:
		print("Unknown feedback type:", type)

func get_feedback_profile(type: FeedbackType) -> Dictionary:
	return feedback_profiles.get(type, {})
