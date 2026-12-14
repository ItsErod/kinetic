extends Node3D

@export var count: int = 6
# World positions; missing entries are filled from markers or the hub edge.
@export var positions: Array[Vector3] = []
var _enabled: bool = true
var _lights: Array[OmniLight3D] = []
var _particles: Array[GPUParticles3D] = []
var _delays: Array[float] = []

func _ready() -> void:
	var markers: Array[Vector3] = []
	for node in get_tree().get_nodes_in_group("steam_vent"):
		if node is Marker3D:
			markers.append(node.global_position)
	while positions.size() < maxi(count, 0):
		positions.append(markers.pick_random() if not markers.is_empty() else Vector3(randf_range(-20.0, 20.0), 0.0, 12.0))
	for i in range(maxi(count, 0)):
		var vent := MeshInstance3D.new()
		var grate := BoxMesh.new()
		grate.size = Vector3(0.7, 0.06, 0.5)
		var dark := StandardMaterial3D.new()
		dark.albedo_color = Color(0.07, 0.08, 0.09)
		grate.material = dark
		vent.mesh = grate
		add_child(vent)
		vent.global_position = positions[i]
		var light := OmniLight3D.new()
		light.position.y = 0.2
		light.omni_range = 2.0
		light.light_energy = 0.0
		light.light_color = Color(1.0, 0.15, 0.6)
		if positions[i].x < -8.0:
			light.light_color = Color(1.0, 0.12, 0.08)
		elif positions[i].x > 8.0:
			light.light_color = Color(0.12, 0.35, 1.0)
		vent.add_child(light)
		_lights.append(light)
		_particles.append(null if DisplayServer.get_name() == "headless" else _make_particles(vent))
		_delays.append(randf_range(3.0, 9.0))

func _make_particles(vent: Node3D) -> GPUParticles3D:
	var particles := GPUParticles3D.new()
	particles.emitting = false
	particles.amount = 24
	particles.lifetime = 1.6
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.position.y = 0.06
	particles.visibility_aabb = AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 7.0, 6.0))
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 18.0
	process.gravity = Vector3.ZERO
	process.initial_velocity_min = 2.5
	process.initial_velocity_max = 2.5
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.15))
	curve.add_point(Vector2(1.0, 1.0))
	var scale_texture := CurveTexture.new()
	scale_texture.curve = curve
	process.scale_curve = scale_texture
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	gradient.colors = PackedColorArray([Color(0.8, 0.83, 0.85, 0.0), Color(0.8, 0.83, 0.85, 0.3), Color(0.8, 0.83, 0.85, 0.0)])
	var ramp := GradientTexture1D.new()
	ramp.gradient = gradient
	process.color_ramp = ramp
	particles.process_material = process
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.8, 0.8)
	quad.material = material
	particles.draw_pass_1 = quad
	particles.visible = _enabled
	vent.add_child(particles)
	return particles

func _process(delta: float) -> void:
	if not _enabled:
		return
	for i in range(_lights.size()):
		_lights[i].light_energy = move_toward(_lights[i].light_energy, 0.0, delta * 0.15)
		_delays[i] -= delta
		if _delays[i] <= 0.0:
			_burst(i)

func _burst(i: int) -> void:
	_delays[i] = randf_range(3.0, 9.0)
	_lights[i].light_energy = 0.24
	if _particles[i] != null:
		_particles[i].restart()
		_particles[i].emitting = true

func set_enabled(v: bool) -> void:
	_enabled = v
	for i in range(_lights.size()):
		_lights[i].light_energy = 0.0
		if _particles[i] != null:
			_particles[i].emitting = false
			_particles[i].visible = v

func burst_all() -> void:
	if _enabled:
		for i in range(_lights.size()):
			_burst(i)
