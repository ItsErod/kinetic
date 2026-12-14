extends Node3D
## Lighting pass for the rainy neon dusk. Upgrades what hub_builder already made
## (environment, wet floor, rain) and adds team neon unless a team_light_rig exists.

const Tuning = preload("res://scripts/tuning.gd")

const RED := Color(1, 0.1, 0.08)
const BLUE := Color(0.1, 0.35, 1)

var _splash: GPUParticles3D = null
var _player: Node3D = null


func _ready() -> void:
	var root: Node = get_parent()
	if root == null:
		root = get_tree().root
	_tune_environment(root)
	_wet_floor(root)
	_boost_rain(root)
	# Deferred so a team_light_rig part added later in PARTS gets a chance to register.
	call_deferred("_maybe_build_team_lights")


func _find_all(node: Node, type_name: String, out: Array) -> void:
	if node.is_class(type_name):
		out.append(node)
	for child in node.get_children():
		_find_all(child, type_name, out)


func _tune_environment(root: Node) -> void:
	var found: Array = []
	_find_all(root, "WorldEnvironment", found)
	if found.is_empty():
		return
	var world_env := found[0] as WorldEnvironment
	if world_env == null:
		return
	var env: Environment = world_env.environment
	if env == null:
		env = Environment.new()
		world_env.environment = env
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = Tuning.LIGHT_VOL_FOG_DENSITY
	env.volumetric_fog_albedo = Tuning.LIGHT_VOL_FOG_ALBEDO
	env.volumetric_fog_emission = Tuning.LIGHT_VOL_FOG_EMISSION
	env.fog_enabled = true
	env.fog_light_color = Tuning.LIGHT_FOG_LIGHT_COLOR
	env.fog_density = Tuning.LIGHT_FOG_DENSITY
	env.glow_enabled = true
	env.glow_bloom = Tuning.LIGHT_GLOW_BLOOM
	env.glow_hdr_threshold = Tuning.LIGHT_GLOW_HDR_THRESHOLD
	env.glow_intensity = Tuning.LIGHT_GLOW_INTENSITY
	env.ssr_enabled = true
	env.ssr_max_steps = Tuning.LIGHT_SSR_MAX_STEPS
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.5
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.18
	env.adjustment_saturation = 0.72
	env.fog_aerial_perspective = 0.35
	env.fog_sky_affect = 0.7
	env.volumetric_fog_length = 96.0
	env.volumetric_fog_anisotropy = 0.35
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Tuning.LIGHT_AMBIENT_COLOR
	env.ambient_light_energy = Tuning.LIGHT_AMBIENT_ENERGY


func _wet_floor(root: Node) -> void:
	var bodies: Array = []
	_find_all(root, "StaticBody3D", bodies)
	var best: MeshInstance3D = null
	var best_area := 0.0
	for b in bodies:
		var body := b as StaticBody3D
		if body == null:
			continue
		if absf(body.global_position.y - Tuning.LIGHT_FLOOR_Y) > Tuning.LIGHT_FLOOR_Y_TOLERANCE:
			continue
		for child in body.get_children():
			var mi := child as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			var size: Vector3 = mi.mesh.get_aabb().size
			var area := size.x * size.z
			if area > best_area:
				best_area = area
				best = mi
	if best == null:
		return
	var mat: StandardMaterial3D = null
	if best.material_override is StandardMaterial3D:
		mat = best.material_override
	elif best.mesh.surface_get_material(0) is StandardMaterial3D:
		mat = best.mesh.surface_get_material(0)
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color(0.30, 0.30, 0.29)
		best.material_override = mat
	mat.roughness = Tuning.LIGHT_FLOOR_ROUGHNESS
	mat.metallic = Tuning.LIGHT_FLOOR_METALLIC


func _boost_rain(root: Node) -> void:
	pass




func _process(_delta: float) -> void:
	pass


func _maybe_build_team_lights() -> void:
	if not is_inside_tree():
		return
	if get_tree().get_first_node_in_group("team_light_rig") != null:
		return
	var x: float = Tuning.LIGHT_TEAM_X
	_team_side(-x, RED)
	_team_side(x, BLUE)
	# Magenta and cyan accents: overhead only, no collision, so lanes stay clear.


func _team_side(x: float, color: Color) -> void:
	for z in [-36.0, -12.0, 12.0, 36.0]:
		var light := OmniLight3D.new()
		light.light_color = color
		light.light_energy = Tuning.LIGHT_TEAM_OMNI_ENERGY
		light.omni_range = Tuning.LIGHT_TEAM_OMNI_RANGE
		light.position = Vector3(x, Tuning.LIGHT_TEAM_OMNI_HEIGHT, z)
		add_child(light)
	# Overhead neon beam along Z plus a floor-flush guide line (visual only).
	_strip(Vector3(0.25, 0.25, 90), Vector3(x, 6.0, 0), color, Tuning.LIGHT_NEON_EMISSION)
	_strip(Vector3(0.12, 0.02, 90), Vector3(x, 0.01, 0), color, Tuning.LIGHT_NEON_EMISSION * 0.5)


func _strip(size: Vector3, pos: Vector3, color: Color, energy: float) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mesh.material = mat
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	add_child(mi)
