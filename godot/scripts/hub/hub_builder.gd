extends Node3D
## Builds the KINETIC graybox hub in code: environment, lighting, floor, walls,
## parkour lane (negative Z), range lane (positive Z), spawns and rain.

const RED := Color(1, 0.1, 0.08)
const BLUE := Color(0.1, 0.35, 1)
const MAGENTA := Color(1, 0.1, 0.8)
const CYAN := Color(0.1, 0.9, 1)
const CONCRETE := Color(0.18, 0.18, 0.2)
const HALF := 60.0
const WALL_H := 8.0


func _ready() -> void:
	_build_environment()
	_build_moonlight()
	_build_floor()
	_build_perimeter()
	_build_team_lighting()
	_build_neon_strips()
	_build_parkour_lane()
	_build_range_lane()
	_build_player_spawn()
	_build_rain()


func _box(size: Vector3, pos: Vector3, color: Color, emission: float = 0.0, group: String = "") -> StaticBody3D:
	var body := StaticBody3D.new()
	var mesh_inst := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	mesh.material = mat
	mesh_inst.mesh = mesh
	body.add_child(mesh_inst)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = pos
	if group != "":
		body.add_to_group(group)
	add_child(body)
	return body


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.04, 0.03, 0.10)
	sky_mat.sky_horizon_color = Color(0.35, 0.10, 0.22)
	sky_mat.ground_bottom_color = Color(0.02, 0.02, 0.03)
	sky_mat.ground_horizon_color = Color(0.15, 0.06, 0.12)
	sky.sky_material = sky_mat
	env.sky = sky
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.ssr_enabled = true
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color(0.25, 0.15, 0.32)
	env.fog_density = 0.015
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.03
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)


func _build_moonlight() -> void:
	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.6, 0.9)
	moon.light_energy = 0.25
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-50, 30, 0)
	add_child(moon)


func _build_floor() -> void:
	var floor_body := _box(Vector3(120, 1, 120), Vector3(0, -0.5, 0), Color(0.08, 0.08, 0.1))
	var mesh_inst := floor_body.get_child(0) as MeshInstance3D
	var mat := (mesh_inst.mesh as BoxMesh).material as StandardMaterial3D
	mat.roughness = 0.12
	mat.metallic = 0.4


func _build_perimeter() -> void:
	var y := WALL_H * 0.5
	_box(Vector3(120, WALL_H, 1), Vector3(0, y, -HALF - 0.5), CONCRETE)
	_box(Vector3(120, WALL_H, 1), Vector3(0, y, HALF + 0.5), CONCRETE)
	_box(Vector3(1, WALL_H, 122), Vector3(-HALF - 0.5, y, 0), CONCRETE)
	_box(Vector3(1, WALL_H, 122), Vector3(HALF + 0.5, y, 0), CONCRETE)


func _build_team_lighting() -> void:
	_team_zone(-24.0, RED)
	_team_zone(24.0, BLUE)
	# Thin emissive strips on the west (red) and east (blue) walls.
	_box(Vector3(0.2, 0.3, 80), Vector3(-HALF + 0.1, 3.5, 0), RED, 4.0)
	_box(Vector3(0.2, 0.3, 80), Vector3(HALF - 0.1, 3.5, 0), BLUE, 4.0)


func _team_zone(x: float, color: Color) -> void:
	for z in [-20.0, 20.0]:
		_omni(Vector3(x, 3.0, z), color)


func _omni(pos: Vector3, color: Color) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 4.0
	light.omni_range = 14.0
	light.position = pos
	add_child(light)


func _build_neon_strips() -> void:
	# North wall (negative Z) and south wall (positive Z) accents.
	_box(Vector3(30, 0.2, 0.2), Vector3(-20, 6.0, -HALF + 0.1), MAGENTA, 4.0)
	_box(Vector3(30, 0.2, 0.2), Vector3(20, 6.0, -HALF + 0.1), CYAN, 4.0)
	_box(Vector3(30, 0.2, 0.2), Vector3(-20, 6.0, HALF - 0.1), CYAN, 4.0)
	_box(Vector3(30, 0.2, 0.2), Vector3(20, 6.0, HALF - 0.1), MAGENTA, 4.0)
	# Vertical accents on side walls.
	_box(Vector3(0.2, 6, 0.2), Vector3(-HALF + 0.1, 3.0, -40), MAGENTA, 4.0)
	_box(Vector3(0.2, 6, 0.2), Vector3(HALF - 0.1, 3.0, 40), CYAN, 4.0)


func _build_parkour_lane() -> void:
	var zs := [-14.0, -30.0, -46.0]
	for i in zs.size():
		var x := -5.0 if i % 2 == 0 else 5.0
		_box(Vector3(0.5, 6, 14), Vector3(x, 3, zs[i]), CONCRETE, 0.0, "wallrun")
	# Mantle boxes: low and high.
	_box(Vector3(3, 1.0, 2), Vector3(-4, 0.5, 10), CONCRETE)
	_box(Vector3(3, 2.0, 2), Vector3(4, 1.0, 10), CONCRETE)
	# Slide ramp.
	var ramp := _box(Vector3(4, 0.4, 10), Vector3(0, 0.6, 20), Color(0.22, 0.22, 0.25))
	ramp.rotation_degrees = Vector3(10, 0, 0)


func _build_range_lane() -> void:
	# Firing line strip.
	_box(Vector3(20, 0.05, 0.3), Vector3(0, 0.025, 30), Color(1, 0.8, 0.1), 2.0)
	for x in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		var marker := Marker3D.new()
		marker.position = Vector3(x, 1.2, 55)
		marker.add_to_group("target_spawn")
		add_child(marker)
	# Low cover.
	for x in [-6.0, 0.0, 6.0]:
		_box(Vector3(2.5, 1.0, 1.0), Vector3(x, 0.5, 42), CONCRETE)


func _build_player_spawn() -> void:
	var spawn := Marker3D.new()
	spawn.position = Vector3(0, 0.1, 0)
	spawn.add_to_group("player_spawn")
	add_child(spawn)


func _build_rain() -> void:
	var rain := GPUParticles3D.new()
	rain.amount = 6000
	rain.lifetime = 1.2
	rain.position = Vector3(0, 22, 0)
	rain.visibility_aabb = AABB(Vector3(-60, -30, -60), Vector3(120, 60, 120))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(60, 1, 60)
	pm.direction = Vector3(0, -1, 0)
	pm.initial_velocity_min = 25.0
	pm.initial_velocity_max = 30.0
	pm.gravity = Vector3(0, -9.8, 0)
	rain.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.02, 0.6)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.6, 0.7, 1.0, 0.35)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	quad.material = mat
	rain.draw_pass_1 = quad
	add_child(rain)
