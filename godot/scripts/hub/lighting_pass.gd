extends Node3D
## GXLIT003: wet overcast concrete, soft sky light and mounted yard practicals.
## Runs after the material/GI parts so their startup defaults cannot erase the look.

const RED := Color("b02a2a")
const BLUE := Color("2e6fd0")
const SKY_GREY := Color("899095")
const WARM := Color(1.0, 0.76, 0.50) # Approximately 3100 K.
const WORLD_MASK := ((1 << 20) - 1) & ~((1 << 17) | (1 << 19))

const CONCRETE_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 room_rects[4]; // World XZ minimum and maximum, supplied by hub_rooms.
uniform int room_count = 0;
uniform vec4 concrete_color : source_color = vec4(0.38, 0.39, 0.38, 1.0);
varying vec3 world_position;
varying vec3 world_normal;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0)), u.x), u.y);
}

float aggregate(vec2 p) {
	return noise(p * 34.0) * 0.7 + noise(p * 79.0) * 0.3;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec2 p = world_position.xz;
	float top = smoothstep(0.7, 0.95, world_normal.y);
	float indoor = 0.0;
	for (int i = 0; i < room_count; i++) {
		vec4 r = room_rects[i];
		indoor = max(indoor, step(r.x, p.x) * step(r.y, p.y)
			* step(p.x, r.z) * step(p.y, r.w));
	}
	// Broad staining and smaller erosion break up the slab independently of UVs.
	float broad = noise(p * 0.24 + vec2(17.0, 9.0));
	float wear = noise(p * 1.7 + vec2(5.0, 23.0));
	vec2 warp = vec2(noise(p * 0.48), noise(p * 0.48 + 37.0)) - 0.5;
	float water = 0.72 * broad + 0.28 * noise(p * 0.67 + warp * 1.5);
	// Fixed seed and threshold give roughly 30 percent puddle coverage outdoors.
	float puddle = smoothstep(0.56, 0.62, water) * top * (1.0 - indoor);
	float damp = smoothstep(0.37, 0.55, water) * top;
	float footprint = max(length(dFdx(p)), length(dFdy(p)));
	float grain_filter = 1.0 - smoothstep(0.012, 0.055, footprint);
	float grain = mix(0.5, aggregate(p), grain_filter);
	// Four metre expansion joints with a narrow recess and chipped shoulders.
	vec2 slab = abs(mod(p + vec2(0.7, 1.3), vec2(4.0)) - 2.0);
	float edge = 2.0 - max(slab.x, slab.y);
	float aa = max(fwidth(edge), 0.002);
	float joint = (1.0 - smoothstep(0.009, 0.009 + aa, edge)) * top * min(1.0, 0.02 / aa);
	float shoulder = (1.0 - smoothstep(0.025, 0.065 + aa, edge)) * top;
	float panel = hash21(floor((p + vec2(0.7, 1.3)) / 4.0));
	vec3 dry = concrete_color.rgb
		* (0.78 + broad * 0.30 + wear * 0.14 + panel * 0.08);
	dry *= 0.92 + grain * 0.16;
	dry *= 1.0 - shoulder * 0.16 * wear;
	vec3 base = dry * mix(1.0, 0.62, damp);
	base = mix(base, dry * 0.35, puddle);
	base *= 1.0 - joint * 0.60 * (1.0 - puddle);
	ALBEDO = mix(base, dry * 0.68, indoor);
	float rough = mix(0.55, 0.80, wear);
	rough = mix(rough, mix(0.20, 0.35, wear), damp);
	rough = mix(rough, mix(0.03, 0.09, wear), puddle);
	ROUGHNESS = mix(rough, 0.18, indoor * top);
	METALLIC = 0.0;
	SPECULAR = mix(0.5, 0.25, puddle); // Water is a dielectric, not a metal mirror.
	AO = 1.0 - joint * 0.28 * (1.0 - puddle);
	AO_LIGHT_AFFECT = 0.25;
	// World-space aggregate slopes fade at distance and flatten beneath water.
	float h = aggregate(p);
	vec2 slope = vec2(aggregate(p + vec2(0.008, 0.0)) - h,
		aggregate(p + vec2(0.0, 0.008)) - h);
	slope *= 0.65 * grain_filter * top * mix(1.0, 0.035, puddle) * mix(1.0, 0.3, indoor);
	vec3 bumped = normalize(world_normal + vec3(-slope.x, 0.0, -slope.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(bumped, 0.0)).xyz);
}
"""

var _world: WorldEnvironment
var _rooms: Array[Dictionary] = []
var _zone := ""


func _ready() -> void:
	set_process(false)
	# material_pass and gi_rig finish on frame two; room shells are ready by then.
	for frame in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	var root := get_parent()
	if root == null:
		return
	_collect_rooms()
	_tune_environment(root)
	_wet_floor(root)
	_tune_surfaces(root)
	_tune_lights(root)
	_tune_local_fog(root)
	_build_practicals(root)
	_tune_reflections(root)
	set_process(true)
	_process(0.0)


func _find_all(node: Node, type_name: String, out: Array) -> void:
	if node.is_class(type_name):
		out.append(node)
	for child in node.get_children():
		_find_all(child, type_name, out)


func _collect_rooms() -> void:
	for area in get_tree().get_nodes_in_group("keep_clear"):
		var label := String(area.name).trim_prefix("KeepClear")
		if label not in ["Armory", "Briefing", "TeamLocker", "RangeLane"]:
			continue
		for child in area.get_children():
			if child is CollisionShape3D and child.shape is BoxShape3D:
				var size: Vector3 = child.shape.size
				var bounds: AABB = child.global_transform * AABB(-size * 0.5, size)
				var rect := Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z))
				_rooms.append({"rect": rect, "zone": "range" if label == "RangeLane" else "interior", "bounds": bounds})


func _tune_environment(root: Node) -> void:
	var found: Array = []
	_find_all(root, "WorldEnvironment", found)
	if found.is_empty():
		return
	_world = found[0] as WorldEnvironment
	var env := _world.environment.duplicate() as Environment if _world.environment != null else Environment.new()
	_world.environment = env
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = SKY_GREY
	sky_mat.sky_horizon_color = SKY_GREY
	sky_mat.ground_horizon_color = SKY_GREY
	sky_mat.ground_bottom_color = Color(0.24, 0.25, 0.26)
	sky_mat.sky_curve = 0.25
	sky_mat.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.46, 0.48, 0.50)
	env.ambient_light_energy = 0.45 # 40 percent below the previous pass's 0.75.
	env.ambient_light_sky_contribution = 0.6
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.3
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.18
	env.adjustment_saturation = 0.72
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 18.0
	env.fog_depth_end = 150.0
	env.fog_depth_curve = 1.6
	env.fog_light_color = SKY_GREY
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.0
	env.fog_sky_affect = 1.0
	env.fog_aerial_perspective = 0.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.006
	env.volumetric_fog_albedo = Color(0.62, 0.65, 0.68)
	env.volumetric_fog_emission = Color(0.012, 0.014, 0.016)
	env.volumetric_fog_length = 150.0
	env.volumetric_fog_anisotropy = 0.2
	env.volumetric_fog_gi_inject = 0.6
	env.volumetric_fog_ambient_inject = 0.35
	env.glow_enabled = true
	env.glow_bloom = 0.04
	env.glow_intensity = 0.85
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_scale = 2.5
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.ssr_enabled = true
	env.ssr_max_steps = 128
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.2
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.ssao_detail = 0.5
	env.ssao_light_affect = 0.25
	env.ssil_enabled = true
	env.ssil_radius = 3.0
	env.ssil_intensity = 0.65
	env.sdfgi_enabled = true
	env.sdfgi_use_occlusion = true
	env.sdfgi_read_sky_light = true
	env.sdfgi_cascades = 4
	env.sdfgi_min_cell_size = 0.25
	env.sdfgi_bounce_feedback = 0.55


func _wet_floor(root: Node) -> void:
	var bodies: Array = []
	_find_all(root, "StaticBody3D", bodies)
	var best: MeshInstance3D
	var best_area := 0.0
	for body: StaticBody3D in bodies:
		for child in body.get_children():
			if not child is MeshInstance3D or child.mesh == null:
				continue
			var bounds: AABB = child.global_transform * child.mesh.get_aabb()
			if absf(bounds.end.y) > 0.3 or bounds.size.y > 1.1:
				continue
			var area := bounds.size.x * bounds.size.z
			if area > best_area:
				best_area = area
				best = child
	if best == null:
		return
	var shader := Shader.new()
	shader.code = CONCRETE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var rects := PackedVector4Array()
	for room: Dictionary in _rooms:
		var rect: Rect2 = room.rect
		rects.append(Vector4(rect.position.x, rect.position.y, rect.end.x, rect.end.y))
	var count := mini(rects.size(), 4)
	rects.resize(4)
	mat.set_shader_parameter("room_rects", rects)
	mat.set_shader_parameter("room_count", count)
	best.material_override = mat
	best.add_to_group("no_material_pass")
	best.gi_mode = GeometryInstance3D.GI_MODE_STATIC


func _surface(item: Node) -> String:
	return str(item.get_meta("surface", item.get_parent().get_meta("surface", "")))


func _tune_surfaces(root: Node) -> void:
	var meshes: Array = []
	_find_all(root, "MeshInstance3D", meshes)
	for item: MeshInstance3D in meshes:
		if item.mesh == null or item.layers & ~WORLD_MASK:
			continue
		var wall := _surface(item) in ["concrete_wall", "concrete_panel", "concrete"]
		for index in item.mesh.get_surface_count():
			var old := item.get_active_material(index) as StandardMaterial3D
			if old == null:
				continue
			var off_team := old.emission_enabled and _forbidden_hue(old.emission)
			if not wall and not off_team:
				continue
			var mat := old.duplicate() as StandardMaterial3D
			if wall:
				mat.roughness = maxf(mat.roughness, 0.78)
				mat.roughness_texture = null
				item.gi_mode = GeometryInstance3D.GI_MODE_STATIC
			if off_team:
				mat.emission_enabled = false
				mat.albedo_color = Color(0.19, 0.20, 0.20)
			if item.material_override != null:
				item.material_override = mat
			else:
				item.set_surface_override_material(index, mat)


func _forbidden_hue(color: Color) -> bool:
	return color.s > 0.25 and ((color.h > 0.20 and color.h < 0.54) or (color.h > 0.70 and color.h < 0.96))


func _tune_lights(root: Node) -> void:
	var lights: Array = []
	_find_all(root, "DirectionalLight3D", lights)
	# Reuse one key, including when overcast_sun_rig is absent. Never stack suns.
	if lights.is_empty():
		var key := DirectionalLight3D.new()
		add_child(key)
		lights.append(key)
	for i in lights.size():
		var key := lights[i] as DirectionalLight3D
		key.light_energy = 0.35 if i == 0 else 0.0
		key.shadow_enabled = i == 0
		key.light_color = Color(0.78, 0.82, 0.87)
		key.light_angular_distance = 12.0
		key.shadow_blur = 4.0
		key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		key.directional_shadow_max_distance = 150.0
		key.light_volumetric_fog_energy = 0.6
		key.rotation_degrees = Vector3(-60, 30, 0)
	# This old rig has free-floating yard fills and floor lights. Its room peers stay.
	for rig in get_tree().get_nodes_in_group("area_lights"):
		if rig.has_method("set_intensity"):
			rig.set_intensity(0.0)
		if rig is Node3D:
			rig.visible = false
	var builder := root.get_node_or_null("HubBuilder")
	if builder != null:
		for child in builder.get_children():
			if child is OmniLight3D:
				child.visible = false
			if child is StaticBody3D:
				for mesh in child.get_children():
					if mesh is MeshInstance3D and mesh.mesh != null:
						var material := mesh.get_active_material(0) as StandardMaterial3D
						if material != null and material.emission_enabled and mesh.mesh.get_aabb().size.z > 40.0:
							mesh.visible = false
	var local_lights: Array = []
	_find_all(root, "Light3D", local_lights)
	for light: Light3D in local_lights:
		if _forbidden_hue(light.light_color):
			light.light_color = Color(0.88, 0.90, 0.92)


func _tune_local_fog(root: Node) -> void:
	var volumes: Array = []
	_find_all(root, "FogVolume", volumes)
	for volume: FogVolume in volumes:
		if not volume.get_parent().is_in_group("fog_zones") or not volume.material is FogMaterial:
			continue
		var mat := volume.material.duplicate() as FogMaterial
		mat.albedo = Color(0.62, 0.65, 0.68)
		mat.emission = Color.BLACK
		mat.density = 0.004
		volume.set_meta("base_density", mat.density)
		volume.material = mat


func _build_practicals(root: Node) -> void:
	# Four compact flood heads bolted to the existing concrete perimeter.
	for side in [-1.0, 1.0]:
		for z in [-28.0, 22.0]:
			_fixture(Vector3(side * 59.97, 6.2, z), Vector3(-side, 0, 0), WARM, true)
	if get_tree().get_first_node_in_group("team_light_rig") != null:
		return
	# Existing column faces provide real support for the short team fixtures.
	if root.get_node_or_null("HubColumns") != null:
		for side in [-1.0, 1.0]:
			for z in [-20.0, 20.0]:
				_fixture(Vector3(side * 19.55, 3.5, z), Vector3(-side, 0, 0), RED if side < 0.0 else BLUE, false)


func _fixture(anchor: Vector3, inward: Vector3, color: Color, flood: bool) -> void:
	var mount := Node3D.new()
	mount.name = "YardFlood" if flood else "TeamFixture"
	mount.add_to_group("no_material_pass")
	add_child(mount)
	mount.global_position = anchor
	mount.look_at(anchor + inward, Vector3.UP)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.12, 0.13, 0.12)
	steel.roughness = 0.73
	steel.metallic = 0.65
	_fixture_box(mount, Vector3(0.22, 0.40, 0.10), Vector3.ZERO, steel)
	_fixture_box(mount, Vector3(0.08, 0.10, 0.40), Vector3(0, 0, -0.19), steel)
	var head := Node3D.new()
	mount.add_child(head)
	head.position = Vector3(0, 0, -0.40)
	head.rotation_degrees.x = -42.0
	var size := Vector3(0.70, 0.38, 0.22) if flood else Vector3(0.48, 0.18, 0.16)
	_fixture_box(head, size, Vector3.ZERO, steel)
	var lens := StandardMaterial3D.new()
	lens.albedo_color = color
	lens.roughness = 0.24
	lens.emission_enabled = true
	lens.emission = color
	lens.emission_energy_multiplier = 12.0 if flood else 3.5
	_fixture_box(head, Vector3(size.x - 0.08, size.y - 0.07, 0.02), Vector3(0, 0, -size.z * 0.5 - 0.01), lens)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 0, -size.z * 0.5 - 0.04)
	spot.light_color = color
	spot.light_energy = 6.0 if flood else 2.0
	spot.spot_range = 24.0 if flood else 8.0
	spot.spot_angle = 48.0 if flood else 55.0
	spot.spot_attenuation = 1.0
	spot.shadow_enabled = true
	spot.light_size = 0.25
	spot.shadow_blur = 2.0
	spot.light_volumetric_fog_energy = 1.2 if flood else 0.35
	head.add_child(spot)


func _fixture_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = mat
	item.position = pos
	parent.add_child(item)


func _tune_reflections(root: Node) -> void:
	var probes: Array = []
	_find_all(root, "ReflectionProbe", probes)
	if probes.is_empty():
		var fallback := ReflectionProbe.new()
		fallback.position = Vector3(0, 6, 0)
		fallback.size = Vector3(124, 16, 124)
		add_child(fallback)
		probes.append(fallback)
	for probe: ReflectionProbe in probes:
		# Include world layer 1. The old rig's mask excluded the actual facility.
		probe.cull_mask = WORLD_MASK
		probe.box_projection = true
		probe.interior = _zone_at(probe.global_position) != "yard"
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		probe.max_distance = 160.0
		probe.enable_shadows = true
		probe.update_mode = ReflectionProbe.UPDATE_ALWAYS
	# Refresh after materials, fixtures and sky have settled, then cache the result.
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
	for probe: ReflectionProbe in probes:
		if is_instance_valid(probe):
			probe.update_mode = ReflectionProbe.UPDATE_ONCE


func _zone_at(pos: Vector3) -> String:
	for room: Dictionary in _rooms:
		var rect: Rect2 = room.rect
		var bounds: AABB = room.bounds
		if pos.y <= bounds.end.y and rect.grow(0.75).has_point(Vector2(pos.x, pos.z)):
			return room.zone
	return "yard"


func _process(_delta: float) -> void:
	if _world == null or _world.environment == null:
		return
	# A dedicated zone controller, if installed, owns runtime exposure.
	if get_tree().get_first_node_in_group("look_zones") != null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var zone := _zone_at(camera.global_position)
	if zone == _zone:
		return
	_zone = zone
	var env := _world.environment
	env.tonemap_exposure = 1.3 if zone == "yard" else (1.1 if zone == "range" else 1.0)
	env.ambient_light_energy = 0.45 if zone == "yard" else (0.18 if zone == "range" else 0.10)
	env.volumetric_fog_density = 0.006 if zone == "yard" else 0.002
	env.glow_intensity = 0.85 if zone == "yard" else 1.0
	env.adjustment_saturation = 0.72 if zone == "yard" else 0.85
