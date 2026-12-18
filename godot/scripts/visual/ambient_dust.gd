extends Node3D
## Ambient dust motes following the player.

var particle_system := GPUParticles3D.new()

func _ready() -> void:
	add_to_group("ambient_dust")

	# Faint white sphere mesh for each mote
	var mesh := SphereMesh.new()
	mesh.radius = 0.012
	mesh.height = 0.024
	mesh.radial_segments = 4
	mesh.rings = 2
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.25)
	mesh.material = mat

	# Slow drifting motes in a box around the origin
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(12, 5, 12)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.15
	pm.gravity = Vector3.ZERO

	particle_system.amount = 600
	particle_system.lifetime = 8.0
	particle_system.draw_pass_1 = mesh
	particle_system.process_material = pm
	particle_system.local_coords = false
	particle_system.visibility_aabb = AABB(Vector3(-12, -5, -12), Vector3(24, 10, 24))
	add_child(particle_system)

	set_process(true)

func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		particle_system.visible = true
		particle_system.global_position = player.global_position
	else:
		particle_system.visible = false

func set_amount_ratio(f: float) -> void:
	particle_system.amount = maxi(1, int(600 * f))
