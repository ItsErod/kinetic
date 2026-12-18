extends Control
## Child of a tablet page. Draws the ARGUS audio waveform (idle, speaking, glitch).

const IDLE := "idle"
const SPEAKING := "speaking"
const GLITCH := "glitch"

var _state: String = IDLE
var _level: float = 0.0
var _glitch_t: float = 0.0
var _time: float = 0.0
var _points: int = 64
var _line_color := Color(0.85, 0.88, 0.92, 1.0)
var _glitch_color := Color(0.9, 0.9, 0.95, 1.0)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)

func set_state(name: String) -> void:
	_state = name
	if name == GLITCH:
		_glitch_t = 0.0
		_level = 1.0

func set_level(x: float) -> void:
	_level = clampf(x, 0.0, 1.0)

func _process(delta: float) -> void:
	_time += delta
	if _state == GLITCH:
		_glitch_t += delta
		if _glitch_t >= 0.3:
			_state = IDLE
			_level = 0.0
		queue_redraw()
	elif _state == SPEAKING:
		_level = clampf(_level + sin(_time * 7.0) * 0.15 * delta, 0.0, 1.0)
		queue_redraw()
	else:
		queue_redraw()

func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 2.0 or h < 2.0:
		return
	var mid: float = h * 0.5
	var amp: float = h * 0.35
	var pts: int = _points
	var step: float = w / float(maxi(pts - 1, 1))
	var col: Color = _line_color
	var jag: bool = _state == GLITCH
	var pts_arr: PackedVector2Array = PackedVector2Array()
	for i in range(pts):
		var x: float = float(i) * step
		var y: float = mid
		if _state == IDLE:
			y = mid + sin(_time * 1.2 + float(i) * 0.3) * amp * 0.04
		elif _state == SPEAKING:
			var env: float = sin(float(i) * 0.5 + _time * 6.0) * cos(float(i) * 0.23 + _time * 3.0)
			y = mid + env * amp * _level
		else:
			var g: float = randf_range(-1.0, 1.0)
			if jag:
				y = mid + g * amp * 0.8
			else:
				y = mid
		pts_arr.append(Vector2(x, y))
	if pts_arr.size() >= 2:
		draw_polyline(pts_arr, col, 1.5, true)
