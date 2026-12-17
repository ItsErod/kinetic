## Autoload this script as DustyFloor in the project settings.

extends Node3D

@export var dust_color: Color = Color(0.5, 0.5, 0.5)
@export var particle_count: int = 100

@onready var dust_particles: CPUParticles3D = CPUParticles3D.new()

func _ready() -> void:
	add_child(dust_particles)
	
	dust_particles.emitting = true
	dust_particles.amount = particle_count
	
	var material := StandardMaterial3D.new()
	material.albedo_color = dust_color
	dust_particles.material_override = material
	
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(10, 10)
	
	var floor := MeshInstance3D.new()
	floor.mesh = floor_mesh
	add_child(floor)
	
	dust_particles.transform.origin.y = -0.1  # Position particles slightly above the floor
