## This script handles navigation speed tuning for a bot using input actions.
extends Node

## Holds the speed at which the bot navigates.
@export var nav_speed: float = 5.0
## Determines the accuracy of the bot's navigation.
@export var nav_accuracy: float = 0.1

## Signal emitted when navigation settings are updated.
signal tuning_updated(nav_speed: float, nav_accuracy: float)

## Initializes input mappings and connects to the input processing function.
func _ready() -> void:
	if not InputMap.has_action("bot_nav_increase_speed"):
		InputMap.add_action("bot_nav_increase_speed")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	if not InputMap.action_has_event("bot_nav_increase_speed", ev):
		InputMap.action_add_event("bot_nav_increase_speed", ev)
	
	if not InputMap.has_action("bot_nav_decrease_speed"):
		InputMap.add_action("bot_nav_decrease_speed")
	var ev2 := InputEventKey.new()
	ev2.physical_keycode = KEY_Q
	if not InputMap.action_has_event("bot_nav_decrease_speed", ev2):
		InputMap.action_add_event("bot_nav_decrease_speed", ev2)
	
	get_tree().connect("input", Callable(self._on_input))

## Handles input events to adjust the bot's navigation speed.
func _on_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if Input.is_action_just_pressed("bot_nav_increase_speed"):
			nav_speed += 1.0
			emit_signal("tuning_updated", nav_speed, nav_accuracy)
		elif Input.is_action_just_pressed("bot_nav_decrease_speed"):
			nav_speed -= 1.0 if nav_speed > 1.0 else 0.0
			emit_signal("tuning_updated", nav_speed, nav_accuracy)

## Processes game logic each frame (currently does nothing).
func _process(delta: float) -> void:
	pass
