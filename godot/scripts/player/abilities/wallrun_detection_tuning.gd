extends Node3D

const InputSetup = preload("res://scripts/input_setup.gd")

## Wallrun Detection Tuning Script
## Contains variables for wallrun detection range, angle, and response time.

@export var WALLRUN_DETECTION_RANGE: float = 1.5 ## Range at which the player can detect walls for wallrunning.
@export var WALLRUN_DETECTION_ANGLE: float = 45.0 ## Angle within which the player can initiate a wallrun.
@export var WALLRUN_RESPONSE_TIME: float = 0.2 ## Time in seconds before the wallrun activation is confirmed after detection.

func _ready() -> void:
	# Ensure that the input actions are registered
	if not InputMap.has_action("move_forward"):
		InputSetup.ensure()

	# Optionally, you could add more initialization code here if needed
