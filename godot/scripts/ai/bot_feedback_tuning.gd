## Autoload or child node: provides exported tuning values for bot feedback.

extends Node

@export var alertness: float = 1.0
@export var response_time: float = 0.5
@export var reaction_variance: float = 0.2
@export var detection_range: float = 25.0
@export var hearing_range: float = 15.0
@export var memory_duration: float = 8.0
@export var aggression: float = 0.7
@export var caution: float = 0.3

func _ready() -> void:
	add_to_group("bot_feedback_tuning")
