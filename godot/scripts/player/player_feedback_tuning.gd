## Autoload: PlayerFeedbackTuning (singleton for player feedback parameters)
extends Node

@export var feedback_duration: float = 0.5
@export var feedback_intensity: float = 1.0
@export var feedback_type: int = 0
@export var max_feedbacks: int = 10
@export var decay_rate: float = 0.8
@export var min_duration: float = 0.1
@export var max_duration: float = 2.0
@export var min_intensity: float = 0.1
@export var max_intensity: float = 3.0

var _active_feedbacks: Array = []
var _last_feedback_time: float = 0.0

func _ready() -> void:
	feedback_duration = clampf(feedback_duration, min_duration, max_duration)
	feedback_intensity = clampf(feedback_intensity, min_intensity, max_intensity)
	_active_feedbacks.clear()

func add_feedback(type: int, duration: float, intensity: float) -> void:
	var clamped_duration := clampf(duration, min_duration, max_duration)
	var clamped_intensity := clampf(intensity, min_intensity, max_intensity)
	if _active_feedbacks.size() >= max_feedbacks:
		_active_feedbacks.pop_front()
	_active_feedbacks.append({
		"type": type,
		"duration": clamped_duration,
		"intensity": clamped_intensity,
		"start_time": Time.get_ticks_msec() / 1000.0
	})

func get_active_feedbacks() -> Array:
	var now := Time.get_ticks_msec() / 1000.0
	var result: Array = []
	for fb in _active_feedbacks:
		if now - fb["start_time"] < fb["duration"]:
			result.append(fb)
	_active_feedbacks = result
	return result

func get_current_intensity() -> float:
	var total := 0.0
	var now := Time.get_ticks_msec() / 1000.0
	for fb in get_active_feedbacks():
		var elapsed: float = now - fb["start_time"]
		var remaining: float = 1.0 - (elapsed / fb["duration"])
		total += fb["intensity"] * remaining
	return total * feedback_intensity

func clear_feedbacks() -> void:
	_active_feedbacks.clear()

func reset() -> void:
	feedback_duration = 0.5
	feedback_intensity = 1.0
	feedback_type = 0
	decay_rate = 0.8
	clear_feedbacks()
