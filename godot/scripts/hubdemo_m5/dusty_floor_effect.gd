extends Node3D

## This script creates a Dusty Floor Effect using CPUParticles3D.

@onready var dust_particles: CPUParticles3D = CPUParticles3D.new()

func _ready() -> void:
	add_child(dust_particles)
	
	dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust_particles.emission_box_extents = Vector3(10, 0.1, 10)
	
	dust_particles.lifetime = 2.0
	dust_particles.speed_scale = 1.5
	dust_particles.gravity = Vector3(0, -2, 0)
	
	dust_particles.color_ramp.interpolate = true
	dust_particles.color_ramp.add_point(0.0, Color(1, 1, 1, 0))
	dust_particles.color_ramp.add_point(0.5, Color(1, 1, 1, 1))
	dust_particles.color_ramp.add_point(1.0, Color(1, 1, 1, 0))
	
	dust_particles.emit = true
