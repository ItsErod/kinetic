extends Node3D

## PlayerFeedbackTuning class manages various player feedback settings.
## This includes durations, intensities, and visual effects to enhance player experience.

@export var feedback_duration: float = 1.0 ## Duration of the feedback effect in seconds.
## Holds the intensity level of the feedback effect ranging from 0.0 to 1.0.
@export var feedback_intensity: float = 1.0 ## Intensity level of the feedback effect (0.0 - 1.0).
## Toggles the enablement of visual feedback effects.
@export var use_visual_effects: bool = true ## Toggle to enable or disable visual feedback effects.

## Called when the node is added to the scene tree for initialization.
func _ready() -> void:
	## Initialize any necessary components or connections here.
	pass

## Function to apply feedback based on current settings.
func apply_feedback() -> void:
	if not use_visual_effects:
		return
	
	## Example of applying visual effects based on feedback intensity.
	var color = Color(1.0, 0.25, 0.2) * feedback_intensity ## Red accent color scaled by intensity.
	
	## Create a simple visual effect node (e.g., a colored panel).
	var feedback_panel := Panel.new()
	feedback_panel.color = color
	feedback_panel.custom_minimum_size = Vector2(100, 100)
	add_child(feedback_panel)
	
	## Schedule the removal of the feedback panel after the specified duration.
	call_deferred("queue_free", feedback_duration)
