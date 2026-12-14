## Child node of the damage indicator UI (or autoload).
extends RefCounted

@export var indicator_size: float = 1.0
@export var indicator_color: Color = Color(1.0, 0.25, 0.2)
@export var fade_duration: float = 0.8

var _size: float = 1.0
var _color: Color = Color(1.0, 0.25, 0.2)
var _fade: float = 0.8


func _init() -> void:
	_size = indicator_size
	_color = indicator_color
	_fade = fade_duration


func get_size() -> float:
	return _size


func get_color() -> Color:
	return _color


func get_fade_duration() -> float:
	return _fade


func set_size(value: float) -> void:
	_size = value
	indicator_size = value


func set_color(value: Color) -> void:
	_color = value
	indicator_color = value


func set_fade_duration(value: float) -> void:
	_fade = value
	fade_duration = value


func apply_settings() -> void:
	_size = indicator_size
	_color = indicator_color
	_fade = fade_duration


func reset_to_defaults() -> void:
	indicator_size = 1.0
	indicator_color = Color(1.0, 0.25, 0.2)
	fade_duration = 0.8
	apply_settings()
