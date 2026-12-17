extends Node3D

@export var dust_color: Color = Color(0.8, 0.8, 0.8)
@export var emission_rate: int = 10

@onready var particles: CPUParticles3D = CPUParticles3D.new()
@onready var static_body: StaticBody3D = StaticBody3D.new()

func _ready() -> void:
	add_child(particles)
	add_child(static_body)

	# Configure CPUParticles3D
	particles.emission_shape = particles.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.5
	particles.emission_rate = emission_rate
	particles.lifetime_randomness = 0.5
	particles.color_ramp.interpolate = true
	particles.color_ramp.colors = [Color(1, 1, 1, 0), dust_color]
	particles.gravity = Vector3(0, -9.81, 0)
	particles.velocity_curve = Curve.new()
	particles.velocity_curve.add_point(0, 5)
	particles.velocity_curve.add_point(1, 2)

	# Configure StaticBody3D
	static_body.collision_shape.shape = SphereShape3D.new()
	static_body.collision_shape.shape.radius = 0.5
	static_body.transform.origin.y += 0.5

	# Add to groups
	add_to_group("AmbientProps")
	add_to_group("StaticProps")
