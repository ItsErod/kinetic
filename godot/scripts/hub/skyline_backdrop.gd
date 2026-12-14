extends Node3D
## Skyline backdrop for the rainy neon dusk: a purple to orange dusk sky with cloud cover, a ring of
## dark PSX towers around the hub with procedural window grids, blinking aircraft warning lights,
## neon billboards and a few haze sheets between the hub and the city. Everything is built in code,
## uses no real lights and draws through a handful of MultiMeshes. Numbers live in tuning.gd "Skyline".
## The skyline materials skip scene fog (the hub fog would hide them at this range) and fake their own
## atmosphere instead, so the fog and glow from lighting_pass.gd stay untouched.

const Tuning = preload("res://scripts/tuning.gd")

## Shared atmosphere: towers fade into the horizon haze near their bases.
const _ATMOS := """
uniform vec4 haze_color : source_color;
uniform float haze_mix = 0.5;
uniform float haze_top = 60.0;
varying float v_world_y;
vec3 atmos(vec3 c) {
	float k = haze_mix * (1.0 - smoothstep(0.0, haze_top, v_world_y));
	return mix(c, haze_color.rgb, k);
}
"""

const _BUILDING_SHADER := """
shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform vec4 base_color : source_color;
%s
void vertex() {
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	ALBEDO = atmos(base_color.rgb);
}
"""

## Instance custom data: x = columns, y = rows, z = seed, w = lit fraction.
const _WINDOW_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform float energy = 2.0;
%s
varying vec4 v_custom;
varying vec3 v_color;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
void vertex() {
	v_custom = INSTANCE_CUSTOM;
	v_color = COLOR.rgb;
	v_world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}
void fragment() {
	vec2 grid = UV * v_custom.xy;
	vec2 cell = floor(grid);
	vec2 f = fract(grid);
	if (f.x < 0.2 || f.x > 0.8 || f.y < 0.28 || f.y > 0.82) {
		discard;
	}
	if (hash(cell + vec2(v_custom.z, v_custom.z * 0.37)) > v_custom.w) {
		discard;
	}
	float b = 0.5 + 0.5 * hash(cell * 1.7 + vec2(v_custom.z + 3.1));
	ALBEDO = atmos(v_color * b * energy);
}
"""

## Instance custom data: x = phase. pattern > 0.5 draws a sign face (frame and text bars).
const _EMISSIVE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
uniform float energy = 2.0;
uniform float blink_rate = 0.0;
uniform float duty = 0.5;
uniform float flicker = 0.0;
uniform float pattern = 0.0;
varying vec3 v_color;
varying float v_phase;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
void vertex() {
	v_color = COLOR.rgb;
	v_phase = INSTANCE_CUSTOM.x;
}
void fragment() {
	float on = 1.0;
	if (blink_rate > 0.0) {
		on = max(step(fract(TIME * blink_rate + v_phase), duty), 0.04);
	}
	float fl = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 9.0 + v_phase * 40.0)) * step(0.7, hash(vec2(floor(TIME * 6.0), v_phase)));
	float lit = 1.0;
	if (pattern > 0.5) {
		vec2 uv = UV;
		float frame = step(uv.x, 0.04) + step(0.96, uv.x) + step(uv.y, 0.08) + step(0.92, uv.y);
		float row = floor(uv.y * 5.0);
		float bar_len = 0.35 + 0.5 * hash(vec2(row, v_phase * 13.0));
		float in_row = step(0.3, fract(uv.y * 5.0)) * step(fract(uv.y * 5.0), 0.7);
		float bar = in_row * step(0.12, uv.x) * step(uv.x, 0.12 + bar_len * 0.76) * step(0.5, row) * step(row, 3.5);
		lit = clamp(frame + bar, 0.0, 1.0);
		lit = max(lit, 0.08);
	}
	ALBEDO = v_color * energy * on * fl * lit;
}
"""

const _HAZE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform vec4 color : source_color;
void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	float a = clamp(1.0 - length(d), 0.0, 1.0);
	a = a * a * smoothstep(0.0, 0.5, UV.y);
	ALBEDO = color.rgb;
	ALPHA = color.a * a;
}
"""

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = Tuning.SKYLINE_SEED
	var root: Node = get_parent()
	if root == null:
		root = get_tree().root
	_apply_sky(root)
	_build_skyline()
	_build_haze()


# ---------------------------------------------------------------- sky

func _find_all(node: Node, type_name: String, out: Array) -> void:
	if node.is_class(type_name):
		out.append(node)
	for child in node.get_children():
		_find_all(child, type_name, out)


func _apply_sky(root: Node) -> void:
	var found: Array = []
	_find_all(root, "WorldEnvironment", found)
	if found.is_empty():
		return
	var world_env := found[0] as WorldEnvironment
	if world_env == null or world_env.environment == null:
		return
	var env: Environment = world_env.environment
	var sky: Sky = env.sky
	if sky == null:
		sky = Sky.new()
		env.sky = sky
	var mat := sky.sky_material as ProceduralSkyMaterial
	if mat == null:
		mat = ProceduralSkyMaterial.new()
		sky.sky_material = mat
	mat.sky_top_color = Tuning.SKYLINE_SKY_TOP
	mat.sky_horizon_color = Tuning.SKYLINE_SKY_HORIZON
	mat.sky_curve = Tuning.SKYLINE_SKY_CURVE
	mat.sky_energy_multiplier = Tuning.SKYLINE_SKY_ENERGY
	mat.ground_horizon_color = Tuning.SKYLINE_GROUND_HORIZON
	mat.ground_bottom_color = Tuning.SKYLINE_GROUND_BOTTOM
	mat.ground_curve = Tuning.SKYLINE_GROUND_CURVE
	mat.sun_angle_max = Tuning.SKYLINE_SUN_ANGLE_MAX
	var noise := FastNoiseLite.new()
	noise.seed = Tuning.SKYLINE_SEED
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = Tuning.SKYLINE_CLOUD_FREQ
	noise.fractal_octaves = 4
	var tex := NoiseTexture2D.new()
	tex.width = Tuning.SKYLINE_CLOUD_TEX_SIZE.x
	tex.height = Tuning.SKYLINE_CLOUD_TEX_SIZE.y
	tex.seamless = true
	tex.noise = noise
	mat.sky_cover = tex
	mat.sky_cover_modulate = Tuning.SKYLINE_CLOUD_TINT
	env.background_mode = Environment.BG_SKY


# ---------------------------------------------------------------- skyline

func _shader_material(code: String) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _set_atmos(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("haze_color", Tuning.SKYLINE_GROUND_HORIZON.lerp(Tuning.SKYLINE_SKY_HORIZON, 0.35))
	mat.set_shader_parameter("haze_mix", 0.55)
	mat.set_shader_parameter("haze_top", Tuning.SKYLINE_HEIGHT_MIN * 2.0)


func _multimesh_node(node_name: String, mesh: Mesh, mat: Material, transforms: Array, colors: Array, customs: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.use_custom_data = not customs.is_empty()
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
		if mm.use_custom_data:
			mm.set_instance_custom_data(i, customs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	return mmi


## West (-X) leans red, east (+X) leans blue, by how far the tower sits to that side.
func _side_tint(c: Color, side: float) -> Color:
	var target: Color = Tuning.SKYLINE_RED if side < 0.0 else Tuning.SKYLINE_BLUE
	return c.lerp(target, Tuning.SKYLINE_SIDE_TINT_AMOUNT * absf(side))


func _window_face(xf: Transform3D, size: Vector2, base_color: Color) -> Array:
	var cols := maxf(1.0, roundf(size.x / Tuning.SKYLINE_WINDOW_CELL.x))
	var rows := maxf(1.0, roundf(size.y / Tuning.SKYLINE_WINDOW_CELL.y))
	var lit := _rng.randf_range(Tuning.SKYLINE_WINDOW_LIT_MIN, Tuning.SKYLINE_WINDOW_LIT_MAX)
	var seed_val := _rng.randf_range(0.0, 500.0)
	return [xf, base_color, Color(cols, rows, seed_val, lit)]


func _build_skyline() -> void:
	var center: Vector3 = Tuning.SKYLINE_CENTER
	var count: int = Tuning.SKYLINE_BUILDING_COUNT
	var r_mid := (Tuning.SKYLINE_RADIUS_MIN + Tuning.SKYLINE_RADIUS_MAX) * 0.5
	var b_xf: Array = []
	var w_xf: Array = []
	var w_col: Array = []
	var w_cus: Array = []
	var l_xf: Array = []
	var l_col: Array = []
	var l_cus: Array = []
	var c_xf: Array = []
	var c_col: Array = []
	var c_cus: Array = []
	var fronts: Array = []  # [basis, front point, width, height, side] per tower for billboards
	var step := TAU / float(count)
	for i in count:
		var ang := step * float(i) + _rng.randf_range(-0.35, 0.35) * step
		# Alternate near and far bands so the ring layers instead of forming a wall.
		var r := _rng.randf_range(Tuning.SKYLINE_RADIUS_MIN, r_mid) if i % 2 == 0 else _rng.randf_range(r_mid, Tuning.SKYLINE_RADIUS_MAX)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var pos := center + dir * r
		var h: float = lerpf(Tuning.SKYLINE_HEIGHT_MIN, Tuning.SKYLINE_HEIGHT_MAX, pow(_rng.randf(), Tuning.SKYLINE_HEIGHT_POWER))
		var w := _rng.randf_range(Tuning.SKYLINE_WIDTH_MIN, Tuning.SKYLINE_WIDTH_MAX)
		var d := _rng.randf_range(Tuning.SKYLINE_WIDTH_MIN, Tuning.SKYLINE_WIDTH_MAX)
		# +Z of the basis faces the hub (QuadMesh fronts face +Z).
		var basis := Basis.looking_at(dir, Vector3.UP).rotated(Vector3.UP, _rng.randf_range(-0.25, 0.25))
		var base_y: float = center.y + Tuning.SKYLINE_BASE_Y
		var mid := Vector3(pos.x, base_y + h * 0.5, pos.z)
		b_xf.append(Transform3D(basis.scaled_local(Vector3(w, h, d)), mid))
		var side := clampf(dir.x, -1.0, 1.0)

		# Window colour for this tower: warm by default, some office white, rare neon accent.
		var wc: Color = Tuning.SKYLINE_WINDOW_WARM
		var roll := _rng.randf()
		if roll < Tuning.SKYLINE_WINDOW_ACCENT_CHANCE:
			wc = Tuning.SKYLINE_MAGENTA if side < 0.0 else Tuning.SKYLINE_CYAN
		elif roll < Tuning.SKYLINE_WINDOW_ACCENT_CHANCE + Tuning.SKYLINE_WINDOW_COOL_CHANCE:
			wc = Tuning.SKYLINE_WINDOW_COOL
		wc = _side_tint(wc, side)

		var face_size := Vector2(w * 0.86, h * 0.9)
		var front_pt := mid + basis.z * (d * 0.5 + 0.08)
		var front := _window_face(Transform3D(basis.scaled_local(Vector3(face_size.x, face_size.y, 1.0)), front_pt), face_size, wc)
		w_xf.append(front[0])
		w_col.append(front[1])
		w_cus.append(front[2])
		if _rng.randf() < Tuning.SKYLINE_WINDOW_SIDE_CHANCE:
			var sgn := -1.0 if _rng.randf() < 0.5 else 1.0
			var side_basis := basis.rotated(basis.y.normalized(), sgn * PI * 0.5)
			var side_size := Vector2(d * 0.86, h * 0.9)
			var side_pt := mid + basis.x * sgn * (w * 0.5 + 0.08)
			var sf := _window_face(Transform3D(side_basis.scaled_local(Vector3(side_size.x, side_size.y, 1.0)), side_pt), side_size, wc)
			w_xf.append(sf[0])
			w_col.append(sf[1])
			w_cus.append(sf[2])

		var top_y := base_y + h
		# Aircraft warning lights on the tall towers: roof centre plus two front corners.
		if h >= Tuning.SKYLINE_WARNING_MIN_HEIGHT:
			var s: float = Tuning.SKYLINE_WARNING_SIZE
			var spots := [Vector3(0, 0, 0), Vector3(-w * 0.45, 0, d * 0.45), Vector3(w * 0.45, 0, d * 0.45)]
			var phase := _rng.randf()
			for k in spots.size():
				var off: Vector3 = basis.x * spots[k].x + basis.z * spots[k].z
				var lift := s * 0.5 + (2.5 if k == 0 else 0.0)
				l_xf.append(Transform3D(basis.scaled_local(Vector3(s, s, s)), Vector3(pos.x, top_y + lift, pos.z) + off))
				l_col.append(Tuning.SKYLINE_WARNING_COLOR)
				l_cus.append(Color(phase + 0.5 * float(k > 0), 0, 0, 0))
			# Small mast under the centre light, drawn as part of the tower multimesh.
			b_xf.append(Transform3D(basis.scaled_local(Vector3(0.5, 2.5, 0.5)), Vector3(pos.x, top_y + 1.25, pos.z)))

		# Red (west) / blue (east) roof strips on some towers.
		if _rng.randf() < Tuning.SKYLINE_CROWN_CHANCE:
			var ch: float = Tuning.SKYLINE_CROWN_HEIGHT
			c_xf.append(Transform3D(basis.scaled_local(Vector3(w + 0.3, ch, d + 0.3)), Vector3(pos.x, top_y - ch * 1.5, pos.z)))
			c_col.append(Tuning.SKYLINE_RED if side < 0.0 else Tuning.SKYLINE_BLUE)
			c_cus.append(Color(_rng.randf(), 0, 0, 0))

		fronts.append([basis, front_pt, w, h, side, base_y])

	# Neon billboards on the hub facing side of random towers, magenta west and cyan east.
	var bb_xf: Array = []
	var bb_col: Array = []
	var bb_cus: Array = []
	var order: Array = range(fronts.size())
	for i in range(order.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = order[i]
		order[i] = order[j]
		order[j] = tmp
	for n in mini(Tuning.SKYLINE_BILLBOARD_COUNT, order.size()):
		var f: Array = fronts[order[n]]
		var basis: Basis = f[0]
		var fp: Vector3 = f[1]
		var w: float = f[2]
		var h: float = f[3]
		var side: float = f[4]
		var base_y: float = f[5]
		var sc := _rng.randf_range(0.7, 1.3)
		var size: Vector2 = Tuning.SKYLINE_BILLBOARD_SIZE * sc
		size.x = minf(size.x, w * 0.95)
		var y := base_y + h * _rng.randf_range(0.55, 0.85)
		var p := Vector3(fp.x, y, fp.z) + basis.z * 0.35
		bb_xf.append(Transform3D(basis.scaled_local(Vector3(size.x, size.y, 1.0)), p))
		var magenta_chance := clampf(0.5 - side * 0.35, 0.0, 1.0)
		bb_col.append(Tuning.SKYLINE_MAGENTA if _rng.randf() < magenta_chance else Tuning.SKYLINE_CYAN)
		bb_cus.append(Color(_rng.randf(), 0, 0, 0))

	var b_mat := _shader_material(_BUILDING_SHADER % _ATMOS)
	b_mat.set_shader_parameter("base_color", Tuning.SKYLINE_BUILDING_COLOR)
	_set_atmos(b_mat)
	var box := BoxMesh.new()
	_multimesh_node("Towers", box, b_mat, b_xf, [], [])

	var w_mat := _shader_material(_WINDOW_SHADER % _ATMOS)
	w_mat.set_shader_parameter("energy", Tuning.SKYLINE_WINDOW_ENERGY)
	_set_atmos(w_mat)
	_multimesh_node("Windows", QuadMesh.new(), w_mat, w_xf, w_col, w_cus)

	var emissive_shader := Shader.new()
	emissive_shader.code = _EMISSIVE_SHADER
	if not l_xf.is_empty():
		var l_mat := ShaderMaterial.new()
		l_mat.shader = emissive_shader
		l_mat.set_shader_parameter("energy", Tuning.SKYLINE_WARNING_ENERGY)
		l_mat.set_shader_parameter("blink_rate", Tuning.SKYLINE_WARNING_RATE)
		l_mat.set_shader_parameter("duty", Tuning.SKYLINE_WARNING_DUTY)
		_multimesh_node("WarningLights", BoxMesh.new(), l_mat, l_xf, l_col, l_cus)
	if not c_xf.is_empty():
		var c_mat := ShaderMaterial.new()
		c_mat.shader = emissive_shader
		c_mat.set_shader_parameter("energy", Tuning.SKYLINE_CROWN_ENERGY)
		_multimesh_node("CrownStrips", BoxMesh.new(), c_mat, c_xf, c_col, c_cus)
	if not bb_xf.is_empty():
		var bb_mat := ShaderMaterial.new()
		bb_mat.shader = emissive_shader
		bb_mat.set_shader_parameter("energy", Tuning.SKYLINE_BILLBOARD_ENERGY)
		bb_mat.set_shader_parameter("flicker", Tuning.SKYLINE_BILLBOARD_FLICKER)
		bb_mat.set_shader_parameter("pattern", 1.0)
		_multimesh_node("NeonBillboards", QuadMesh.new(), bb_mat, bb_xf, bb_col, bb_cus)


# ---------------------------------------------------------------- haze

func _build_haze() -> void:
	var xfs: Array = []
	var n: int = Tuning.SKYLINE_HAZE_COUNT
	var size: Vector2 = Tuning.SKYLINE_HAZE_SIZE
	for i in n:
		var ang := TAU * float(i) / float(n) + _rng.randf_range(-0.2, 0.2)
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var r: float = Tuning.SKYLINE_HAZE_RADIUS * _rng.randf_range(0.9, 1.15)
		var pos: Vector3 = Tuning.SKYLINE_CENTER + dir * r + Vector3(0, Tuning.SKYLINE_HAZE_Y, 0)
		var basis := Basis.looking_at(dir, Vector3.UP)
		xfs.append(Transform3D(basis.scaled_local(Vector3(size.x, size.y, 1.0)), pos))
	var mat := _shader_material(_HAZE_SHADER)
	mat.set_shader_parameter("color", Tuning.SKYLINE_HAZE_COLOR)
	var mmi := _multimesh_node("Haze", QuadMesh.new(), mat, xfs, [], [])
	mmi.sorting_offset = -50.0
