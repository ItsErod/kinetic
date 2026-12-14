extends Node3D
## Ambient dust motes following the player.

@onready var particle_system := GPUParticles3D.new()
@onready var gradient_texture := GradientTexture2D.new()

group = "ambient_dust"

func _ready() -> void:
	# Setup gradient texture
	var gradient := Gradient.new()
	gradient.add_color_point(0.0, Color(1.0, 1.0, 1.0, 0.25))
	gradient_texture.gradient = gradient
	
	# Setup particle system
	particle_system.amount = 600
	particle_system.lifetime = 8.0
	particle_system.particles_mesh = SphereMesh.new()
	particle_system.particles_mesh.radius = 0.012
	particle_system.local_coords = false
	particle_system.visibility_aabb = AABB(Vector3(-12, -5, -12), Vector3(24, 10, 24))
	particle_system.emission_shape_type = ParticleSystem3DEmissionShapeType.EMISSION_SHAPE_BOX
	particle_system.emission_box_extents = Vector3(12, 5, 12)
	particle_system.emission_velocity_curve = Curve.new()
	particle_system.emission_velocity_curve.add_point(Vector2(0.0, 0.05))
	particle_system.emission_velocity_curve.add_point(Vector2(1.0, 0.15))
	particle_system.process_material.default_shader_parameters["texture_albedo"] = gradient_texture
	add_child(particle_system)
	
	set_process(true)

func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		particle_system.transform.origin = player.global_transform.origin
	else:
		particle_system.visible = false

func set_amount_ratio(f: float) -> void:
	particle_system.amount = int(600 * f)
