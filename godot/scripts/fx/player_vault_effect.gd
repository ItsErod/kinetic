## Autoload this script as PlayerVaultEffect in Project Settings.

extends Node3D
@export var color: Color = Color(1.0, 0.25, 0.2)
@export var intensity: float = 1.0

@onready var particles: GPUParticles3D = $Particles
@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("player")

func _ready() -> void:
	if particles:
		particles.color_ramp.colors = [color, color.darkened(0.5)]
		particles.emission_shape = 2  # Sphere shape
		particles.emission_sphere_radius = 0.5
		particles.lifetime_randomness = 0.2
		particles.speed_scale = intensity * 5.0

func _process(delta: float) -> void:
	if player and particles:
		particles.transform.origin = player.global_transform.origin
