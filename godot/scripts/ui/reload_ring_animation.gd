## Child node of the reload UI panel; draws a circular progress ring for reloads.
class_name ReloadRingAnimation
extends Control

signal reload_started
signal reload_finished

@export var animation_speed: float = 1.0
@export var ring_color: Color = Color(1.0, 0.25, 0.2)
@export var ring_width: float = 6.0
@export var ring_radius: float = 40.0

var _progress: float = 0.0
var _active: bool = false
var _reload_time: float = 1.0
var _last_time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress = 0.0
	_active = false

func start_reload(duration: float) -> void:
	_reload_time = maxf(duration, 0.01)
	_progress = 0.0
	_active = true
	_last_time = Time.get_ticks_msec() / 1000.0
	reload_started.emit()

func stop_reload() -> void:
	_active = false
	_progress = 0.0

func _process(delta: float) -> void:
	if not _active:
		return
	var now := Time.get_ticks_msec() / 1000.0
	var dt := maxf(now - _last_time, 0.0)
	_last_time = now
	_progress += (dt / _reload_time) * animation_speed
	if _progress >= 1.0:
		_progress = 1.0
		_active = false
		reload_finished.emit()
	queue_redraw()

func _draw() -> void:
	if not _active and _progress <= 0.0:
		return
	var center := Vector2(size.x * 0.5, size.y * 0.5)
	var r := minf(ring_radius, minf(size.x, size.y) * 0.45)
	var start_angle := -PI * 0.5
	var end_angle := start_angle + TAU * _progress
	draw_arc(center, r, start_angle, end_angle, 64, ring_color, ring_width, true)
	draw_arc(center, r, start_angle, start_angle + TAU, 64, Color(1, 1, 1, 0.15), ring_width, true)
