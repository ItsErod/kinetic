## Manages a hitstop effect by controlling time scaling and timer.
extends Node

## max_duration|Maximum duration for the hitstop effect.
@export var max_duration: float = 0.15

## timer|Timer node used to manage the hitstop duration.
@onready var timer := Timer.new()

## is_stopped|Indicates whether the hitstop effect is currently active.
var is_stopped: bool = false
## current_duration|Current duration of the active hitstop effect.
var current_duration: float = 0.0
## original_time_scale|Stores the original time scale before applying hitstop.
var original_time_scale: float = 1.0

## _ready()|Initializes the timer with settings for hitstop.
func _ready() -> void:
	timer.name = "HitStopTimer"
	timer.wait_time = max_duration
	timer.one_shot = true
	timer.ignore_time_scale = true
	add_child(timer)
	
	timer.timeout.connect(_on_timer_timeout)

## stop(duration, scale)|Starts or extends the hitstop effect with given parameters.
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

## _on_timer_timeout()|Resets the game's time scale after the hitstop ends.
func _on_timer_timeout() -> void:
	if is_stopped:
		is_stopped = false
		Engine.time_scale = original_time_scale
