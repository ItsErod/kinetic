extends Node3D

## Slide Hop Ability Tuning
## This script defines the tuning parameters for the slide hop ability.

@export var slide_hop_speed: float = 10.0 ## Speed of the slide hop movement.
@export var slide_hop_jump_height: float = 5.0 ## Height of the slide hop jump.
@export var slide_hop_cooldown: float = 2.0 ## Cooldown time between slide hops.

func _ready() -> void:
	## Ensure that the input actions are registered.
	if not InputMap.has_action("slidehop"):
		InputMap.add_action("slidehop")
	
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E ## Assuming 'E' key is used for slide hop.
	if not InputMap.action_has_event("slidehop", ev):
		InputMap.action_add_event("slidehop", ev)

	print("Slide Hop Tuning ready with speed:", slide_hop_speed, ", jump height:", slide_hop_jump_height, ", cooldown:", slide_hop_cooldown)
