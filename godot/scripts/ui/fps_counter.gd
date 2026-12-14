extends CanvasLayer
## Autoload: add this script as an autoload node (e.g. "FPSCounter") in Project Settings.


@onready var _label: Label = _make_label()

var _frames: Array[float] = []
var _enabled: bool = false
var _last_time: float = 0.0
var _last_update: float = 0.0


func _ready() -> void:
	layer = 100
	_last_time = Time.get_ticks_msec()
	_last_update = _last_time
	_register_toggle_action()
	_enabled = _read_setting()
	_apply_enabled()
	_update_label()


func _process(_delta: float) -> void:
	if not _enabled:
		return
	var now := Time.get_ticks_msec()
	var dt := now - _last_time
	_last_time = now
	_frames.append(float(dt))
	if _frames.size() > 300:
		_frames.remove_at(0)
	if now - _last_update >= 500:
		_last_update = now
		_update_label()


func set_enabled(on: bool) -> void:
	_enabled = on
	_write_setting(on)
	_apply_enabled()


func _register_toggle_action() -> void:
	if not InputMap.has_action("toggle_fps"):
		InputMap.add_action("toggle_fps")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F3
		InputMap.action_add_event("toggle_fps", ev)


func _read_setting() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") != OK:
		return false
	return cfg.get_value("video", "show_fps", false)


func _write_setting(on: bool) -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://settings.cfg")
	cfg.set_value("video", "show_fps", on)
	cfg.save("user://settings.cfg")


func _apply_enabled() -> void:
	_label.visible = _enabled
	if _enabled:
		_frames.clear()


func _update_label() -> void:
	if _frames.is_empty():
		_label.text = "FPS: --"
		return
	var n := _frames.size()
	var sum := 0.0
	for f in _frames:
		sum += f
	var avg_ms := sum / float(n)
	var fps := 1000.0 / avg_ms if avg_ms > 0.0 else 0.0
	var min_ms := INF
	for f in _frames:
		if f < min_ms:
			min_ms = f
	var p1_low := 1000.0 / min_ms if min_ms > 0.0 else 0.0
	_label.text = "FPS: %d  %s ms  1%%low: %d" % [int(fps), _fmt_ms(avg_ms), int(p1_low)]
	_label.modulate = _color_for(fps)


func _color_for(fps: float) -> Color:
	if fps >= 120.0:
		return Color(0.3, 1.0, 0.3)
	elif fps >= 60.0:
		return Color(1.0, 0.9, 0.2)
	else:
		return Color(1.0, 0.25, 0.2)


func _fmt_ms(v: float) -> String:
	return "%.1f" % v


func _make_label() -> Label:
	var l := Label.new()
	l.position = Vector2(1080, 8)
	l.anchor_left = 1.0
	l.anchor_right = 1.0
	l.offset_left = -260.0
	l.offset_top = 8.0
	l.offset_right = -12.0
	l.offset_bottom = 30.0
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_size_override("font_size", 14)
	l.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.visible = false
	add_child(l)
	return l
