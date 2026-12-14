extends Node3D

@export var cup_count: int = 2
@export var steam_puff_count: int = 12

var rng: RandomNumberGenerator

func _ready():
	add_to_group("hubdemo_props")
	rng = RandomNumberGenerator.new()
	rng.seed = 1234

	for i in range(cup_count):
		var cup = _create_coffee_mug(Vector3(i * 0.5, 0, 0))
		add_child(cup)

	var thermos = _create_thermos(Vector3(1.5, 0, 0))
	add_child(thermos)

func _create_coffee_mug(position: Vector3) -> Node3D:
	var mug = Node3D.new()
	mug.position = position

	var body = MeshInstance3D.new()
	body.mesh = CylinderMesh.new()
	body.mesh.radius = 0.1
	body.mesh.height = 0.2
	var body_material = StandardMaterial3D.new()
	body_material.albedo_color = Color(0.4, 0.25, 0.1)
	body_material.roughness = 0.8
	body.material_override = body_material
	mug.add_child(body)

	var handle = MeshInstance3D.new()
	handle.mesh = TorusMesh.new()
	handle.mesh.major_radius = 0.05
	handle.mesh.minor_radius = 0.02
	var handle_material = StandardMaterial3D.new()
	handle_material.albedo_color = Color(0.4, 0.25, 0.1)
	handle_material.roughness = 0.8
	handle.material_override = handle_material
	handle.position = Vector3(0, 0.15, -0.1)
	mug.add_child(handle)

	var liquid = MeshInstance3D.new()
	liquid.mesh = CylinderMesh.new()
	liquid.mesh.radius = 0.08
	liquid.mesh.height = 0.01
	var liquid_material = StandardMaterial3D.new()
	liquid_material.albedo_color = Color(0.4, 0.25, 0.1)
	liquid_material.transparency = StandardMaterial3D.TRANSPARENCY_ALPHA
	liquid.material_override = liquid_material
	liquid.position = Vector3(0, 0.1, 0)
	mug.add_child(liquid)

	var steam = CPUParticles3D.new()
	steam.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.1
	steam.lifetime = 2.5
	steam.speed_scale = 0.35
	steam.gravity = Vector3(0, -0.1, 0)
	steam.spread = 0.5
	steam.color_initial = Color(1, 1, 1, 0.15)
	steam.color_final = Color(1, 1, 1, 0)
	steam.material_override = StandardMaterial3D.new()
	mug.add_child(steam)

	return mug

func _create_thermos(position: Vector3) -> Node3D:
	var thermos = Node3D.new()
	thermos.position = position

	var body = MeshInstance3D.new()
	body.mesh = CylinderMesh.new()
	body.mesh.radius = 0.1
	body.mesh.height = 0.3
	var body_material = StandardMaterial3D.new()
	body_material.albedo_color = Color(0.4, 0.25, 0.1)
	body_material.roughness = 0.8
	body.material_override = body_material
	thermos.add_child(body)

	var cap = MeshInstance3D.new()
	cap.mesh = CapsuleMesh.new()
	cap.mesh.radius = 0.1
	cap.mesh.height = 0.2
	var cap_material = StandardMaterial3D.new()
	cap_material.albedo_color = Color(0.4, 0.25, 0.1)
	cap_material.roughness = 0.8
	cap.material_override = cap_material
	cap.position = Vector3(0, 0.3, 0)
	thermos.add_child(cap)

	return thermos
