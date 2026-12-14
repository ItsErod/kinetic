## Autoload or child node: player movement input mapper tuning helper.
extends RefCounted

@export var mouse_sensitivity: float = 1.0
@export var mouse_deadzone: float = 0.05
@export var mouse_invert_x: bool = false
@export var mouse_invert_y: bool = false

@export var gamepad_sensitivity: float = 1.0
@export var gamepad_deadzone: float = 0.15
@export var gamepad_invert_x: bool = false
@export var gamepad_invert_y: bool = false

var _defaults: Dictionary = {}


func _init() -> void:
	_defaults = {
		"mouse_sensitivity": mouse_sensitivity,
		"mouse_deadzone": mouse_deadzone,
		"mouse_invert_x": mouse_invert_x,
		"mouse_invert_y": mouse_invert_y,
		"gamepad_sensitivity": gamepad_sensitivity,
		"gamepad_deadzone": gamepad_deadzone,
		"gamepad_invert_x": gamepad_invert_x,
		"gamepad_invert_y": gamepad_invert_y,
	}


func apply_mouse(sensitivity: float, deadzone: float, invert_x: bool, invert_y: bool) -> void:
	mouse_sensitivity = sensitivity
	mouse_deadzone = deadzone
	mouse_invert_x = invert_x
	mouse_invert_y = invert_y


func apply_gamepad(sensitivity: float, deadzone: float, invert_x: bool, invert_y: bool) -> void:
	gamepad_sensitivity = sensitivity
	gamepad_deadzone = deadzone
	gamepad_invert_x = invert_x
	gamepad_invert_y = invert_y


func reset_mouse() -> void:
	mouse_sensitivity = _defaults["mouse_sensitivity"]
	mouse_deadzone = _defaults["mouse_deadzone"]
	mouse_invert_x = _defaults["mouse_invert_x"]
	mouse_invert_y = _defaults["mouse_invert_y"]


func reset_gamepad() -> void:
	gamepad_sensitivity = _defaults["gamepad_sensitivity"]
	gamepad_deadzone = _defaults["gamepad_deadzone"]
	gamepad_invert_x = _defaults["gamepad_invert_x"]
	gamepad_invert_y = _defaults["gamepad_invert_y"]


func reset_all() -> void:
	reset_mouse()
	reset_gamepad()


func get_mouse_settings() -> Dictionary:
	return {
		"sensitivity": mouse_sensitivity,
		"deadzone": mouse_deadzone,
		"invert_x": mouse_invert_x,
		"invert_y": mouse_invert_y,
	}


func get_gamepad_settings() -> Dictionary:
	return {
		"sensitivity": gamepad_sensitivity,
		"deadzone": gamepad_deadzone,
		"invert_x": gamepad_invert_x,
		"invert_y": gamepad_invert_y,
	}


func get_all_settings() -> Dictionary:
	return {
		"mouse": get_mouse_settings(),
		"gamepad": get_gamepad_settings(),
	}


func apply_settings(data: Dictionary) -> void:
	if data.has("mouse"):
		var m: Dictionary = data["mouse"]
		apply_mouse(
			float(m.get("sensitivity", mouse_sensitivity)),
			float(m.get("deadzone", mouse_deadzone)),
			bool(m.get("invert_x", mouse_invert_x)),
			bool(m.get("invert_y", mouse_invert_y))
		)
	if data.has("gamepad"):
		var g: Dictionary = data["gamepad"]
		apply_gamepad(
			float(g.get("sensitivity", gamepad_sensitivity)),
			float(g.get("deadzone", gamepad_deadzone)),
			bool(g.get("invert_x", gamepad_invert_x)),
			bool(g.get("invert_y", gamepad_invert_y))
		)
