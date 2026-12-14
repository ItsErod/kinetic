extends Node
## Match timer that counts down a round timer. Exports: round_seconds := 300.0. Signals: tick(seconds_left: int), round_started, round_ended. Funcs start(), stop(), reset(), pause(on: bool), format_time(seconds: float) -> String returning M:SS. Adds itself to group "match_timer". Also builds a small CanvasLayer label at top center showing the time, red below 30 seconds.

@export var round_seconds: float = 300.0
signal tick(seconds_left: int)
signal round_started
signal round_ended

var _timer: Timer
var _label: Label
var _canvas_layer: CanvasLayer
var _paused: bool = false
var _seconds_left: int = 0

func _ready() -> void:
	add_to_group("match_timer")
	_build_ui()
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.one_shot = false
	_timer.connect("timeout", self, "_on_timeout")
	add_child(_timer)

func _build_ui() -> void:
	_canvas_layer = CanvasLayer.new()
	add_child(_canvas_layer)
	
	var panel = Panel.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	panel.color = Color(0.06, 0.07, 0.09, 0.85)
	_canvas_layer.add_child(panel)
	
	_label = Label.new()
	_label.text = format_time(round_seconds)
	_label.font_color = Color(1.0, 1.0, 1.0)
	_label.font_color = Color(1.0, 1.0, 1.0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.rect_min_size = Vector2(100, 50)
	_label.rect_position = Vector2((get_viewport_rect().size.x - 100) / 2, 10)
	panel.add_child(_label)

func start() -> void:
	_seconds_left = round_seconds
	_timer.start()
	emit_signal("round_started")
	_update_label()

func stop() -> void:
	_timer.stop()
	_update_label()

func reset() -> void:
	_seconds_left = round_seconds
	_update_label()

func pause(on: bool) -> void:
	_paused = on
	if on:
		_timer.stop()
	else:
		_timer.start()
	_update_label()

func format_time(seconds: float) -> String:
	var minutes = int(seconds / 60)
	var secs = int(seconds % 60)
	return "%02d:%02d" % [minutes, secs]

func _on_timeout() -> void:
	if _paused:
		return
	_seconds_left -= 1
	if _seconds_left <= 0:
		_seconds_left = 0
		_timer.stop()
		emit_signal("round_ended")
	else:
		emit_signal("tick", _seconds_left)
	_update_label()

func _update_label() -> void:
	_label.text = format_time(_seconds_left)
	if _seconds_left <= 30:
		_label.font_color = Color(1.0, 0.25, 0.2)
	else:
		_label.font_color = Color(1.0, 1.0, 1.0)
