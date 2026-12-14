extends Node

@export var max_duration: float = 0.15

@onready var timer := Timer.new()

var is_stopped: bool = false
var current_duration: float = 0.0
var original_time_scale: float = 1.0

func _ready() -> void:
	timer.name = "HitStopTimer"
	timer.wait_time = max_duration
	timer.one_shot = true
	timer.ignore_time_scale = true
	add_child(timer)
	
	timer.timeout.connect(_on_timer_timeout)

func stop(duration: float = 0.05, scale: float = 0.05) -> void:
	if duration > max_duration:
		duration = max_duration
	
	if is_stopped:
		if duration > current_duration:
			current_duration = duration
			timer.wait_time = duration
			timer.start()
	else:
		is_stopped = true
		current_duration = duration
		original_time_scale = Engine.time_scale
		Engine.time_scale = scale
		timer.start()

func _on_timer_timeout() -> void:
	if is_stopped:
		is_stopped = false
		Engine.time_scale = original_time_scale
