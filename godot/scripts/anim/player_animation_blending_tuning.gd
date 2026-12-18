extends Node3D

## Player Animation Blending Tuning
## Allows for the adjustment of blending weights between different animations.

@export var idle_blend_weight: float = 0.5
## Holds the blend weight for running animations.
@export var run_blend_weight: float = 0.5
## Holds the blend weight for jumping animations.
@export var jump_blend_weight: float = 0.5

## Initializes the player node, setting up input actions.
func _ready() -> void:
	# Ensure input actions are registered
	if not InputMap.has_action("move_forward"):
		InputMap.add_action("move_forward")
	# Checks if the "move_back" action is already registered.
	if not InputMap.has_action("move_back"):
		InputMap.add_action("move_back")
	# Checks if the "move_left" action is already registered.
	if not InputMap.has_action("move_left"):
		InputMap.add_action("move_left")
	# Checks if the "move_right" action is already registered.
	if not InputMap.has_action("move_right"):
		InputMap.add_action("move_right")
	# Checks if the "jump" action is already registered.
	if not InputMap.has_action("jump"):
		InputMap.add_action("jump")

	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	# Adds the 'W' key to the "move_forward" action if not already present.
	if not InputMap.action_has_event("move_forward", ev):
		InputMap.action_add_event("move_forward", ev)

	ev.physical_keycode = KEY_S
	if not InputMap.action_has_event("move_back", ev):
		InputMap.action_add_event("move_back", ev)

	ev.physical_keycode = KEY_A
	if not InputMap.action_has_event("move_left", ev):
		InputMap.action_add_event("move_left", ev)

	ev.physical_keycode = KEY_D
	if not InputMap.action_has_event("move_right", ev):
		InputMap.action_add_event("move_right", ev)

	ev.physical_keycode = KEY_SPACE
	if not InputMap.action_has_event("jump", ev):
		InputMap.action_add_event("jump", ev)
