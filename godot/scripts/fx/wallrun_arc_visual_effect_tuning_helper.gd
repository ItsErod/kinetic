extends Node3D

## Wallrun Arc Visual Effect Tuning Helper
## Manages tuning parameters for the wallrun arc visual effect.

@export var arc_color := Color(1.0, 0.25, 0.2) # Red accent
## Intensity level of the arc light, affecting its brightness.
@export var arc_intensity := 1.0 # Intensity of the arc light
## Duration of the arc effect in seconds.
@export var arc_duration := 2.0 # Duration of the arc effect in seconds

## Radius of the arc at its starting point.
@export var start_radius := 0.1 # Radius at the start of the arc
## Radius of the arc at its ending point.
@export var end_radius := 0.5 # Radius at the end of the arc
## Height of the arc at its starting point.
@export var start_height := 1.0 # Height at the start of the arc
## Height of the arc at its ending point.
@export var end_height := 3.0 # Height at the end of the arc
## Number of segments used to draw the arc, influencing its smoothness.
@export var num_segments := 20 # Number of segments in the arc

## Time taken for the arc to fully fade in.
@export var fade_in_time := 0.5 # Time to fade in the arc
## Time taken for the arc to fully fade out.
@export var fade_out_time := 0.5 # Time to fade out the arc

## Initializes the node and sets up input actions for wallrunning.
func _ready() -> void:
	# Ensure input actions are registered
	if not InputMap.has_action("wallrun"):
		InputMap.add_action("wallrun")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	if not InputMap.action_has_event("wallrun", ev):
		InputMap.action_add_event("wallrun", ev)

	# Connect signals or initialize other components here if needed
