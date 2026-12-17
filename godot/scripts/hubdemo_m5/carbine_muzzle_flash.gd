## Autoload this script as "CarbineMuzzleFlash" in the project settings.

extends Node3D

@export var flash_color: Color = Color(1.0, 0.8, 0.6)
@export var intensity: float = 1.5

@onready var mesh_instance: MeshInstance3D = $MeshInstance
@onready var particles: CPUParticles3D = $CPUParticles

func _ready() -> void:
	if not mesh_instance or not particles:
		return
	
	# Set up the mesh instance
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(0.1, 0.1, 0.1)
	mesh_instance.mesh = box_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = flash_color
	mesh_instance.material_override = material
	
	# Set up the particles
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.1
	particles.color_ramp.interpolate = true
	particles.color_ramp.add_point(0.0, Color(1.0, 0.8, 0.6))
	particles.color_ramp.add_point(1.0, Color(0.5, 0.3, 0.2))
	particles.lifetime_randomness = 0.5
	particles.speed_scale = intensity
	
	# Hide the particles initially
	particles.visible = false

func trigger_flash() -> void:
	if not particles:
		return
	
	# Update the flash color and intensity
	particles.color_ramp.set_point_color(0, flash_color)
	particles.speed_scale = intensity
	
	# Trigger the particles
	particles.visible = true
	await get_tree().create_timer(0.1).timeout
	particles.visible = false
