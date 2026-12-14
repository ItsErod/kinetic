extends CanvasLayer
## Boot screen: covers the screen while the hub builds, then fades out and frees itself.
## In headless mode it frees immediately so the smoke test stays fast.

const FILL_TIME := 1.6
const QuietMode = preload("res://scripts/debug/quiet_mode.gd")
const FADE_TIME := 0.4
const TIPS_PATH := "res://scripts/ui/loading_tips.gd"
const FALLBACK_TIPS := [
	"Wallrun into a jump to keep your speed.",
	"Slide down slopes to build momentum.",
	"Red team holds the west side, blue holds the east.",
	"Crouch while sprinting to slide.",
	"Reload behind cover, not in the open.",
	"Open the wrist tablet to check stats and settings.",
]

const RED := Color(1.0, 0.18, 0.22)
const BLUE := Color(0.2, 0.55, 1.0)

var _root: Control
var _bar: ProgressBar
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_CAPTURED
var _elapsed := 0.0
var _done := false


func _ready() -> void:
	layer = 200
	if DisplayServer.get_name() == "headless":
		queue_free()
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_prev_mouse_mode = Input.mouse_mode
	if _prev_mouse_mode == Input.MOUSE_MODE_VISIBLE:
		_prev_mouse_mode = Input.MOUSE_MODE_CAPTURED
	QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_build()


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_root)

	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(560, 0)
	center.add_child(box)

	box.add_child(_accent(RED))

	var title := _label("KINETIC", 96, Color(0.95, 0.95, 0.97))
	title.add_theme_constant_override("outline_size", 0)
	box.add_child(title)

	var version := str(ProjectSettings.get_setting("application/config/version", "dev"))
	box.add_child(_label("v" + version, 18, Color(0.6, 0.6, 0.65)))
	box.add_child(_label("facility link establishing", 22, Color(0.8, 0.82, 0.86)))

	box.add_child(_accent(BLUE))

	_bar = ProgressBar.new()
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.value = 0.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(560, 14)
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.08, 0.08, 0.1)
	bar_bg.border_color = Color(0.3, 0.3, 0.35)
	bar_bg.set_border_width_all(2)
	bar_bg.anti_aliasing = false
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.85, 0.85, 0.9)
	bar_fill.anti_aliasing = false
	_bar.add_theme_stylebox_override("background", bar_bg)
	_bar.add_theme_stylebox_override("fill", bar_fill)
	box.add_child(_bar)

	var tip := _label("TIP: " + _pick_tip(), 16, Color(0.7, 0.7, 0.75))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(560, 0)
	box.add_child(tip)


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 1))
	l.add_theme_constant_override("shadow_offset_x", 3)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Chunky PSX look: no antialiasing, no hinting on the default font.
	var font := SystemFont.new()
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.font_weight = 800
	l.add_theme_font_override("font", font)
	return l


func _accent(color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.custom_minimum_size = Vector2(560, 2)
	return r


func _pick_tip() -> String:
	var tips: Array = FALLBACK_TIPS
	if ResourceLoader.exists(TIPS_PATH):
		var script = load(TIPS_PATH)
		if script is GDScript:
			var consts: Dictionary = script.get_script_constant_map()
			var found = consts.get("TIPS", null)
			if found is Array and found.size() > 0:
				tips = found
	var pick = tips[randi() % tips.size()]
	return str(pick)


func _process(delta: float) -> void:
	if _done or _bar == null:
		return
	_elapsed += delta
	_bar.value = clampf(_elapsed / FILL_TIME, 0.0, 1.0)
	if _elapsed >= FILL_TIME:
		_done = true
		_fade_out()


func _fade_out() -> void:
	var tween := create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, FADE_TIME)
	tween.tween_callback(_finish)


func _finish() -> void:
	if is_inside_tree():
		QuietMode.set_mouse_mode(_prev_mouse_mode)
	queue_free()
