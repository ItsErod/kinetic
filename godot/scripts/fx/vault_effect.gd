## Autoload this script as VaultEffect in Project Settings.

extends Node2D

@export var particle_texture: Texture2D
@export var emission_count: int = 10

signal started
signal stopped

@onready var particles := GPUParticles3D.new()

func _ready() -> void:
	add_to_group("player_vault")
	add_child(particles)
	
	particles.texture = particle_texture
	particles.emission_count = emission_count
	particles.transform.origin = Vector3(0, 0, 0)
	
	hide()

func start_effect() -> void:
	if not is_visible():
		emit_signal("started")
		show()
		particles.visible = true
		particles.processing = true

func stop_effect() -> void:
	if is_visible():
		emit_signal("stopped")
		hide()
		particles.visible = false
		particles.processing = false
