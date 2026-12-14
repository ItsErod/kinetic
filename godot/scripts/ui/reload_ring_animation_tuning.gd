## Child node of the player HUD (or any CanvasItem) that drives a reload ring animation.
extends CanvasItem

signal reload_animation_started
signal reload_animation_finished

@export_group("Reload Ring Settings")
@export var animation_speed: float = 1.0
@export var ring_scale: float = 1.0
@export var ring_color: Color = Color(1.0, 0.25, 0.2)

var _progress: float = 0.0
var _active: bool = false
var _duration: float = 2.0

func _ready() -> void:
	set_process(true)

func start_reload(duration: float = 2.0) -> void:
	_duration = maxf(duration, 0.1)
	_progress = 0.0
	_active = true
	reload_animation_started.emit()

func _process(delta: float) -> void:
	if not _active:
		return
	_progress += (delta / _duration) * animation_speed
	if _progress >= 1.0:
		_progress = 1.0
		_active = false
		reload_animation_finished.emit()

func _draw() -> void:
	if not _active and _progress <= 0.0:
		return
	var radius: float = 40.0 * ring_scale
	var center := Vector2.ZERO
	draw_arc(center, radius, 0.0, TAU, 32, ring_color, 3.0, true)
	if _active:
		var end_angle: float = TAU * _progress
		draw_arc(center, radius, 0.0, end_angle, 32, Color(1.0, 1.0, 1.0, 0.9), 3.0, true)
