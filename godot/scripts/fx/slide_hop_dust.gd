## This script manages the visual effect of dust particles during a player's slide hop action in a 3D game.
extends Node3D

## Holds the color used for the dust particles.
@export var dust_color: Color = Color(1.0, 0.25, 0.2) # Red accent color
## Determines the number of dust particles emitted.
@export var dust_amount: int = 10

## References the player node in the scene.
@onready var player := get_tree().get_first_node_in_group("player")

## Initializes the dust effect and sets up event connections.
func _ready() -> void:
	if player == null:
		return
	
	var dust_effect := GPUParticles3D.new()
	dust_effect.name = "SlideHopDustEffect"
	add_child(dust_effect)
	
	dust_effect.emitting = false
	dust_effect.amount = dust_amount
	dust_effect.color = dust_color
	dust_effect.gravity = Vector3.DOWN * 9.81
	dust_effect.lifetime_randomness = 0.5
	dust_effect.explosiveness = 0.5
	dust_effect.spread = 45.0
	dust_effect.particle_size = 0.1
	dust_effect.linear_acceleration = Vector3.UP * 5.0
	dust_effect.radial_velocity = 2.0
	
	player.slide_hop_started.connect(_start_dust_effect)
	player.slide_hop_ended.connect(_stop_dust_effect)

## Starts emitting the dust particles when the slide hop begins.
func _start_dust_effect() -> void:
	if $SlideHopDustEffect != null:
		$SlideHopDustEffect.emitting = true

## Stops emitting the dust particles when the slide hop ends.
func _stop_dust_effect() -> void:
	if $SlideHopDustEffect != null:
		$SlideHopDustEffect.emitting = false
