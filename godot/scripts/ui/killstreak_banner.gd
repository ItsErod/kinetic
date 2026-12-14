## Killstreak banner: add as a child of the main UI CanvasLayer.
class_name KillstreakBanner
extends Control

var _label: Label
var _tween: Tween
var _pending: int = 0
var _busy: bool = false

func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 42)
	_label.add_theme_color_override("font_color", Color(1.0, 0.25, 0.2))
	_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_label.add_theme_constant_override("shadow_offset_x", 2)
	_label.add_theme_constant_override("shadow_offset_y", 2)
	_label.position = Vector2(0, 70)
	_label.size = Vector2(1024, 60)
	_label.pivot_offset = Vector2(512, 30)
	_label.scale = Vector2(0.01, 0.01)
	_label.modulate = Color(1, 1, 1, 0)
	add_child(_label)
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	size = Vector2(1024, 120)

func show_streak(count: int) -> void:
	if _busy:
		_pending = count
		return
	_busy = true
	_label.text = _label_text(count)
	_label.scale = Vector2(0.01, 0.01)
	_label.modulate = Color(1, 1, 1, 0)
	visible = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label, "scale", Vector2(1, 1), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_label, "modulate:a", 1.0, 0.15)
	_tween.tween_interval(1.2)
	_tween.tween_property(_label, "modulate:a", 0.0, 0.4)
	_tween.tween_property(_label, "scale", Vector2(1.15, 1.15), 0.4)
	await _tween.finished
	visible = false
	_busy = false
	if _pending > 0:
		var c: int = _pending
		_pending = 0
		show_streak(c)

func _label_text(count: int) -> String:
	if count >= 5:
		return "RAMPAGE"
	if count == 3:
		return "TRIPLE KILL"
	if count == 2:
		return "DOUBLE KILL"
	return "%d KILL STREAK" % count
