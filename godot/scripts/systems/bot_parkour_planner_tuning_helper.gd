extends Node3D

## Bot Parkour Planner Tuning Helper
## A helper script to assist with bot parkour planner tuning.

@export var gravity_scale: float = 1.0
## Jump strength applied when the bot jumps.
@export var jump_strength: float = 5.0
## Wall jump strength applied when the bot performs a wall jump.
@export var wall_jump_strength: float = 7.0
## Maximum speed of the bot.
@export var max_speed: float = 10.0
## Acceleration rate of the bot.
@export var acceleration: float = 2.0
## Deceleration rate of the bot.
@export var deceleration: float = 4.0

## Signal emitted at the start of parkour planning.
signal parkour_planner_start()
## Signal emitted at the end of parkour planning.
signal parkour_planner_end()

## Initializes input actions and connects signals to relevant nodes.
func _ready() -> void:
	# Register input actions if they don't already exist
	if not InputMap.has_action("bot_parkour_start"):
		InputMap.add_action("bot_parkour_start")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	if not InputMap.action_has_event("bot_parkour_start", ev):
		InputMap.action_add_event("bot_parkour_start", ev)

	# Connect signals if the relevant nodes exist
	var bot_node = get_tree().get_first_node_in_group("bots")
	if bot_node != null and bot_node.has_method("connect"):
		bot_node.connect("parkour_start", Callable(self, "_on_parkour_start"))
		bot_node.connect("parkour_end", Callable(self, "_on_parkour_end"))

## Handles the parkour start event by emitting the parkour_planner_start signal.
func _on_parkour_start() -> void:
	emit_signal("parkour_planner_start")

## Handles the parkour end event by emitting the parkour_planner_end signal.
func _on_parkour_end() -> void:
	emit_signal("parkour_planner_end")

## Adjusts the gravity scale of the bot's movement.
func adjust_gravity_scale(new_value: float) -> void:
	gravity_scale = new_value

func adjust_jump_strength(new_value: float) -> void:
	jump_strength = new_value

## Adjusts the wall jump strength of the bot.
func adjust_wall_jump_strength(new_value: float) -> void:
	wall_jump_strength = new_value

## Adjusts the maximum speed of the bot.
func adjust_max_speed(new_value: float) -> void:
	max_speed = new_value

## Adjusts the acceleration rate of the bot.
func adjust_acceleration(new_value: float) -> void:
	acceleration = new_value

## Adjusts the deceleration rate of the bot.
func adjust_deceleration(new_value: float) -> void:
	deceleration = new_value
