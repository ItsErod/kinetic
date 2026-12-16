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
	# Register input actions. The action must exist before an event can be added to it.
	_bind("bot_nav_obstacle_avoidance_toggle", KEY_E)
	_bind("bot_nav_increase_avoidance_distance", KEY_Q)
	_bind("bot_nav_decrease_avoidance_distance", KEY_Z)


static func _bind(action: String, code: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	InputMap.action_add_event(action, ev)


# SceneTree has no "input" signal; the node gets keys through _unhandled_input instead.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.is_action("bot_nav_obstacle_avoidance_toggle"):
		obstacle_avoidance_enabled = not obstacle_avoidance_enabled
		navigation_changed.emit(obstacle_avoidance_enabled, avoidance_distance)
	elif event.is_action("bot_nav_increase_avoidance_distance"):
		avoidance_distance = clampf(avoidance_distance + 1.0, min_avoidance_distance, max_avoidance_distance)
		navigation_changed.emit(obstacle_avoidance_enabled, avoidance_distance)
	elif event.is_action("bot_nav_decrease_avoidance_distance"):
		avoidance_distance = clampf(avoidance_distance - 1.0, min_avoidance_distance, max_avoidance_distance)
		navigation_changed.emit(obstacle_avoidance_enabled, avoidance_distance)
