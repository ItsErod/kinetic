## This script initializes and configures a GPU particle system for dust effects in a 3D scene.
extends Node3D

## Holds the reference to the GPU particles node used for creating dust effects.
@onready var dust_particles := GPUParticles3D.new()

## Called when the node enters the scene tree; sets up the dust particle system.
func _ready() -> void:
	# Create and configure the dust particles
	dust_particles.name = "HubDustProp"
	dust_particles.amount = 100
	dust_particles.lifetime = 5.0
	dust_particles.speed_scale = 1.5
	dust_particles.gravity = Vector3(0.0, -9.81, 0.0)
	dust_particles.spread = 360.0
	dust_particles.color_initial = Color(0.5, 0.5, 0.5, 1.0)
	dust_particles.color_final = Color(0.2, 0.2, 0.2, 0.0)
	dust_particles.scale_min = Vector3(0.1, 0.1, 0.1)
	dust_particles.scale_max = Vector3(0.3, 0.3, 0.3)

	# Set emission shape to point (default is already point, so this line can be omitted)
	# dust_particles.emission_shape = GPUParticles3D.EMISSION_SHAPE_POINT

	# Add the particle system to the scene
	add_child(dust_particles)
