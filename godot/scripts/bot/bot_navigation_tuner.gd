extends Node

## Bot Navigation Tuner
## Adjusts bot navigation parameters with exported variables and input actions.

@export var obstacle_avoidance_enabled: bool = true
## Sets the distance at which bots start avoiding obstacles.
@export var avoidance_distance: float = 10.0
## Defines the maximum distance for obstacle avoidance.
@export var max_avoidance_distance: float = 50.0
## Defines the minimum distance for obstacle avoidance.
@export var min_avoidance_distance: float = 5.0

## Emitted when any navigation parameter changes.
signal navigation_changed(obstacle_avoidance_enabled: bool, avoidance_distance: float)

## Initializes the node by setting up input actions and connecting signals.
func _ready() -> void:
	# Register input actions
	if not InputMap.has_action("bot_nav_obstacle_avoidance_toggle"):
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		InputMap.action_add_event("bot_nav_obstacle_avoidance_toggle", ev)
	
	# Checks if the "bot_nav_increase_avoidance_distance" action exists in the input map.
	if not InputMap.has_action("bot_nav_increase_avoidance_distance"):
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_Q
		InputMap.action_add_event("bot_nav_increase_avoidance_distance", ev)
	
	# Checks if the "bot_nav_decrease_avoidance_distance" action exists in the input map.
	if not InputMap.has_action("bot_nav_decrease_avoidance_distance"):
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_Z
		InputMap.action_add_event("bot_nav_decrease_avoidance_distance", ev)
	
	# Connect signals
	get_tree().connect("input", Callable(self, "_on_input"))

## Handles input events to adjust navigation parameters.
func _on_input(event: InputEvent) -> void:
	if event is InputEventKey:
		# Toggles the obstacle avoidance feature when the corresponding key is pressed.
		if Input.is_action_just_pressed("bot_nav_obstacle_avoidance_toggle"):
			obstacle_avoidance_enabled = not obstacle_avoidance_enabled
			navigation_changed.emit(obstacle_avoidance_enabled, avoidance_distance)
		
		if Input.is_action_just_pressed("bot_nav_increase_avoidance_distance"):
			avoidance_distance = clamp(avoidance_distance + 1.0, min_avoidance_distance, max_avoidance_distance)
			navigation_changed.emit(obstacle_avoidance_enabled, avoidance_distance)
		
		if Input.is_action_just_pressed("bot_nav_decrease_avoidance_distance"):
			avoidance_distance = clamp(avoidance_distance - 1.0, min_avoidance_distance, max_avoidance_distance)
			navigation_changed.emit(obstacle_avoidance_enabled, avoidance_distance)
