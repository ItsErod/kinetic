extends CanvasLayer
## KINETIC screen wipe (rerouted job c54, inbox M14): a full screen black fade on CanvasLayer 100, with a LINKING line
## and a thin progress bar for the hub load. Joins group "screen_wipe".
## API (await each one):
##   await wipe.flash_to_black(duration)    fades to black (0 s sets it at once)
##   await wipe.fade_in(duration)           fades back to clear
##   wipe.show_linking(on), wipe.set_progress(v 0 to 1), wipe.alpha() -> float, wipe.is_busy()
## signal finished(to_black: bool) after each fade.

signal finished(to_black: bool)

const CYAN := Color(0.3, 0.9, 1.0)
const MUTED := Color(0.55, 0.6, 0.66)

var rect: ColorRect
var linking: Label
var bar_back: ColorRect
var bar: ColorRect
var _from := 0.0
var _to := 0.0
var _t := -1.0
var _len := 0.0


func _init() -> void:
	name = "ScreenWipe"
	layer = 100
	add_to_group("screen_wipe")
	rect = ColorRect.new()
	rect.name = "Black"
	rect.color = Color(0, 0, 0, 0)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(rect)
	linking = Label.new()
	linking.name = "Linking"
	linking.text = "LINKING"
	linking.add_theme_font_size_override("font_size", 22)
	linking.add_theme_color_override("font_color", CYAN)
	linking.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	linking.set_anchors_preset(Control.PRESET_CENTER)
	linking.position = Vector2(-150, -30)
	linking.size = Vector2(300, 30)
	linking.visible = false
	rect.add_child(linking)
	bar_back = ColorRect.new()
	bar_back.color = Color(MUTED, 0.35)
	bar_back.set_anchors_preset(Control.PRESET_CENTER)
	bar_back.position = Vector2(-120, 12)
	bar_back.size = Vector2(240, 3)
	bar_back.visible = false
	rect.add_child(bar_back)
	bar = ColorRect.new()
	bar.color = CYAN
	bar.size = Vector2(0, 3)
	bar_back.add_child(bar)


func flash_to_black(duration: float) -> void:
	_start(1.0, duration)
	if _t >= 0.0:
		await finished


func fade_in(duration: float) -> void:
	_start(0.0, duration)
	if _t >= 0.0:
		await finished


func alpha() -> float:
	return rect.color.a


func is_busy() -> bool:
	return _t >= 0.0


func show_linking(on: bool) -> void:
	linking.visible = on
	bar_back.visible = on
	if on:
		set_progress(0.0)


func set_progress(v: float) -> void:
	bar.size = Vector2(240.0 * clampf(v, 0.0, 1.0), 3.0)


func progress() -> float:
	return bar.size.x / 240.0


func _start(to: float, duration: float) -> void:
	_from = rect.color.a
	_to = to
	if duration <= 0.0 or is_equal_approx(_from, to):
		_t = -1.0
		rect.color.a = to
		finished.emit(to >= 1.0)
		return
	_len = duration
	_t = 0.0


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	var k := clampf(_t / _len, 0.0, 1.0)
	rect.color.a = lerpf(_from, _to, k * k * (3.0 - 2.0 * k))
	if k >= 1.0:
		_t = -1.0
		rect.color.a = _to
		finished.emit(_to >= 1.0)
