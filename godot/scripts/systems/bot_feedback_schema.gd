extends Node3D

## Bot Feedback Schema
## Defines how bots react to different stimuli like player movements and environmental changes.
## Exported vars include response times and response intensities.

@export var response_time_movement: float = 0.5 ## Time it takes for bot to respond to player movement
## Intensity of the bot's reaction to player movements.
@export var response_intensity_movement: int = 75 ## Intensity of bot's reaction to player movement (0-100)

## Time taken by the bot to react to sounds.
@export var response_time_sound: float = 1.0 ## Time it takes for bot to respond to sound
## Intensity of the bot's reaction to sounds.
@export var response_intensity_sound: int = 50 ## Intensity of bot's reaction to sound (0-100)

## Time taken by the bot to react to visual stimuli.
@export var response_time_visual: float = 0.8 ## Time it takes for bot to respond to visual stimuli
## Intensity of the bot's reaction to visual stimuli.
@export var response_intensity_visual: int = 60 ## Intensity of bot's reaction to visual stimuli (0-100)

## Time taken by the bot to react to environmental changes.
@export var response_time_environmental: float = 2.0 ## Time it takes for bot to respond to environmental changes
## Intensity of the bot's reaction to environmental changes.
@export var response_intensity_environmental: int = 40 ## Intensity of bot's reaction to environmental changes (0-100)

## Initializes the bot feedback schema and connects it to the feedback system.
func _ready() -> void:
	add_to_group("AI")
	add_to_group("Feedback")
	
	# Connect signals if the target nodes exist
	var feedback_system = get_tree().get_first_node_in_group("FeedbackSystem")
	if feedback_system and feedback_system.has_method("connect_feedback_schema"):
		feedback_system.connect_feedback_schema(self)
