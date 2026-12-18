## This script configures sliding and hopping animations for a player character.
extends Node3D

## The speed at which the player slides.
@export var slide_speed: float = 5.0
## The height of the player's hop.
@export var hop_height: float = 1.0
## The duration of the player's hop animation.
@export var hop_duration: float = 0.5

## Reference to the player character node.
@onready var player: CharacterBody3D = $Player

## Called when the node is added to the scene tree.
func _ready() -> void:
	if player != null:
		player.slide_speed = slide_speed
		player.hop_height = hop_height
		player.hop_duration = hop_duration
	else:
		push_error("SlideHopAnimationTuning: Player node not found.")
