extends Node3D

@export var slide_speed: float = 5.0
@export var hop_height: float = 1.0
@export var hop_duration: float = 0.5

@onready var player: CharacterBody3D = $Player

func _ready() -> void:
	if player != null:
		player.slide_speed = slide_speed
		player.hop_height = hop_height
		player.hop_duration = hop_duration
	else:
		push_error("SlideHopAnimationTuning: Player node not found.")
