## Child of a Control node in the HUD. Call set_match_time(seconds) to update.

extends Control

signal time_up

@export var timer_color: Color = Color(1.0, 1.0, 1.0)
@export var font_size: int = 32
@export var time_format: String = "MM:SS"

var _label: Label
var _remaining: float = 0.0
var _finished: bool = false

func _ready() -> void:
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", timer_color)
	_label.text = "00:00"
	add_child(_label)

func set_match_time(seconds: float) -> void:
	_remaining = seconds
	_finished = false
	_update_display()

func _process(delta: float) -> void:
	if _finished:
		return
	_remaining -= delta
	if _remaining <= 0.0:
		_remaining = 0.0
		_finished = true
		time_up.emit()
	_update_display()

func _update_display() -> void:
	var total := int(_remaining)
	var minutes := total / 60
	var secs := total % 60
	_label.text = "%02d:%02d" % [minutes, secs]
