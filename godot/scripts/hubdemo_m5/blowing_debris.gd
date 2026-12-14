extends Node3D

@export var paper_count: int = 24
@export var dust_count: int = 40
@export var emission_box_size: Vector3 = Vector3(20, 0.5, 20)
@export var paper_speed_min: float = 1.5
@export var paper_speed_max: float = 3.0
@export var lifetime: float = 8.0

var rng: RandomNumberGenerator

func _ready():
	add_to_group("hubdemo_props")
	
	rng = RandomNumberGenerator.new()
	rng.seed = 1234
	
	_create_paper_particles()
	_create_dust_particles()

func _create_paper_particles():
	var paper_particles = CPUParticles3D.new()
	add_child(paper_particles)
	
	paper_particles.amount = paper_count
	paper_particles.lifetime = lifetime
	
	var paper_mesh = QuadMesh.new()
	paper_mesh.size = Vector2(0.15, 0.2)
	
	var paper_material = StandardMaterial3D.new()
	paper_material.albedo_color = Color(0.8, 0.8, 0.8)
	paper_material.metallic = 0.0
	paper_material.roughness = 0.8
	paper_material.double_sided = true
	
	var paper_instance = MeshInstance3D.new()
	paper_instance.mesh = paper_mesh
	paper_instance.material_override = paper_material
	
	paper_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	paper_particles.emission_box_extents = emission_box_size / 2.0
	
	paper_particles.velocity_curve.set_point(0, Vector2(0, paper_speed_min))
	paper_particles.velocity_curve.set_point(1, Vector2(1, paper_speed_max))
	
	paper_particles.angular_velocity = rng.randf() * 360.0
	paper_particles.gravity = Vector3(0, -9.81, 0)
	
	paper_particles.add_child(paper_instance)

func _create_dust_particles():
	var dust_particles = CPUParticles3D.new()
	add_child(dust_particles)
	
	dust_particles.amount = dust_count
	dust_particles.lifetime = lifetime
	
	var dust_mesh = QuadMesh.new()
	dust_mesh.size = Vector2(0.05, 0.05)
	
	var dust_material = StandardMaterial3D.new()
	dust_material.albedo_color = Color(0.5, 0.5, 0.5, 0.25)
	dust_material.metallic = 0.0
	dust_material.roughness = 0.8
	dust_material.double_sided = true
	
	var dust_instance = MeshInstance3D.new()
	dust_instance.mesh = dust_mesh
	dust_instance.material_override = dust_material
	
	dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust_particles.emission_box_extents = emission_box_size / 2.0
	
	dust_particles.velocity_curve.set_point(0, Vector2(0, paper_speed_min))
	dust_particles.velocity_curve.set_point(1, Vector2(1, paper_speed_max))
	
	dust_particles.angular_velocity = rng.randf() * 360.0
	dust_particles.gravity = Vector3(0, -9.81, 0)
	
	dust_particles.add_child(dust_instance)
