## Autoload or child of CanvasLayer; add to group "ui".
class_name PlayerFeedbackUI
extends CanvasLayer

signal feedback_started(text: String, style: String)
signal feedback_ended(text: String, style: String)

@export var feedback_duration: float = 2.0
@export var feedback_style: String = "info"

var _label: Label
var _panel: Panel
var _timer: float = 0.0
var _active: bool = false
var _current_text: String = ""
var _current_style: String = ""

func _ready() -> void:
	layer = 10
	add_to_group("ui")
	_build_ui()
	_label.text = ""
	_label.visible = false
	_panel.visible = false

func _build_ui() -> void:
	_panel = Panel.new()
	_panel.name = "FeedbackPanel"
	_panel.size = Vector2(320, 64)
	_panel.position = Vector2(0, 0)
	_panel.visible = false
	add_child(_panel)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.85)
	style.border_color = Color(1.0, 0.25, 0.2, 0.6)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	_panel.add_theme_stylebox_override("panel", style)

	_label = Label.new()
	_label.name = "FeedbackLabel"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.size = Vector2(320, 64)
	_label.position = Vector2(0, 0)
	_label.add_theme_color_override("font_color", Color(0.92, 0.93, 0.95))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	_label.add_theme_constant_override("shadow_offset_x", 1)
	_label.add_theme_constant_override("shadow_offset_y", 1)
	add_child(_label)

func _process(delta: float) -> void:
	if not _active:
		return
	_timer -= delta
	if _timer <= 0.0:
		_hide()

func show_feedback(text: String, style: String = "") -> void:
	if style.is_empty():
		style = feedback_style
	_current_text = text
	_current_style = style
	_timer = feedback_duration
	_active = true
	_apply_style(style)
	_label.text = text
	_label.visible = true
	_panel.visible = true
	_center()
	feedback_started.emit(text, style)

func _apply_style(style: String) -> void:
	var accent := Color(0.92, 0.93, 0.95)
	match style:
		"danger", "error", "red":
			accent = Color(1.0, 0.25, 0.2)
		"info", "blue":
			accent = Color(0.25, 0.55, 1.0)
		"success", "green":
			accent = Color(0.3, 0.9, 0.4)
		"warning", "yellow":
			accent = Color(1.0, 0.85, 0.2)
		_:
			accent = Color(0.92, 0.93, 0.95)
	_label.add_theme_color_override("font_color", accent)
	var sb := _panel.get_theme_stylebox("panel")
	if sb and sb is StyleBoxFlat:
		sb.border_color = accent * Color(1.0, 1.0, 1.0, 0.6)

func _center() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var size := vp.get_visible_rect().size
	_label.position = (size - _label.size) * 0.5 + Vector2(0, -size.y * 0.18)
	_panel.position = _label.position

func _hide() -> void:
	_active = false
	_label.visible = false
	_panel.visible = false
	feedback_ended.emit(_current_text, _current_style)

func hide_feedback() -> void:
	if _active:
		_hide()
