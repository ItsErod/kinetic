extends RefCounted
## Shared materials are cached by canonical name. Duplicate before customizing.

const TEXTURE_PATH := "res://assets/local/textures/%s/%s_%s.png"
const DEFAULT_NAME := "concrete_wall"
const NOISE_SIZE := 512
const NOISE_SEED := 2371
const NOISE_FREQUENCY := 0.065
const BUMP_STRENGTH := 2.0
const GRAIN_LOW := Color(0.78, 0.78, 0.78)
const MIN_FLOOR_LUMA := 0.26
const MIN_ROUGHNESS := 0.30
## SURFACES tints were tuned for the noise fallback. A real CC0 albedo already carries its colour,
## so with a texture set the tint is pulled this far toward white (median luma target 0.30 to 0.40).
const TEXTURED_TINT_LERP := 0.6
const WET_ALBEDO := 0.62
const PUDDLE_NORMAL_SCALE := 0.1
const WET_PARENTS := {
	"concrete_floor_wet": "concrete_floor",
	"concrete_dark_wet": "concrete_dark",
	"dirt_wet": "dirt",
	"grate_wet": "grate",
}
## Hero sets (i01i, render-photoreal-4k.md section 10): wall run surfaces and anything within 2 m of the
## player path get 1024 px per m. A <set>_hero folder holds a 4096 set authored for the row tile; without
## one the 2048 base set is tiled at HERO_TILE_M. Hero materials also get a detail normal at 0.25 m.
const HERO_SUFFIX := "_hero"
const HERO_TILE_M := 2.0
const HERO_DETAIL_PATH := "res://assets/local/textures/detail_%s/detail_%s_normal.png"
const HERO_DETAIL_TILE_M := 0.25
const HERO_DETAIL_STRENGTH := 0.4
const HERO_DETAIL_LOW := 0.86
const HERO_NOISE_SEED := 7741
const HERO_NOISE_FREQUENCY := 0.11
const HERO_BUMP_STRENGTH := 1.4
## Detail normal family by surface prefix (kinetic-refs detail_<family> sets).
const DETAIL_FAMILIES := {
	"concrete": "concrete",
	"asphalt": "concrete",
	"dirt": "concrete",
	"roof": "concrete",
	"floor": "steel",
	"metal": "steel",
	"gunmetal": "steel",
	"grate": "steel",
	"plastic": "polymer",
	"wood": "polymer",
	"rubber": "rubber",
	"fabric": "rubber",
	"leather": "rubber",
}
const ALIASES := {
	"concrete": "concrete_wall",
	"steel": "metal_stained",
	"metal": "metal_painted",
}

# Tile size in meters, tint, roughness, metallic, local texture folder, optional ORM roughness scale.
const SURFACES := {
	"concrete_floor": [4.0, Color(0.34, 0.34, 0.34), 0.72, 0.0, "concrete_floor"],
	"concrete_wall": [4.0, Color(0.37, 0.36, 0.34), 0.78, 0.0, "concrete_board"],
	"concrete_dark": [4.0, Color(0.18, 0.18, 0.18), 0.85, 0.0, "concrete_scorch"],
	"asphalt": [4.0, Color(0.15, 0.15, 0.15), 0.9, 0.0, "asphalt"],
	"metal_painted": [2.0, Color(0.29, 0.28, 0.23), 0.55, 0.3, "metal_painted"],
	"metal_stained": [2.0, Color(0.30, 0.30, 0.30), 0.5, 0.8, "steel_stained"],
	"metal_rusty": [2.0, Color(0.30, 0.24, 0.20), 0.8, 0.4, "steel_rust"],
	"gunmetal": [1.0, Color(0.12, 0.12, 0.12), 0.45, 0.9, "gunmetal"],
	"grate": [1.0, Color(0.2, 0.2, 0.2), 0.6, 0.8, "grate"],
	"rubber": [1.0, Color(0.06, 0.06, 0.06), 0.9, 0.0, "rubber"],
	"plastic_dark": [1.0, Color(0.08, 0.08, 0.08), 0.6, 0.0, "plastic_dark"],
	"wood_pallet": [1.0, Color(0.32, 0.28, 0.22), 0.8, 0.0, "wood_pallet"],
	"fabric_tech": [1.0, Color(0.2, 0.2, 0.2), 0.95, 0.0, "fabric"],
	"leather_worn": [1.0, Color(0.26, 0.21, 0.17), 0.55, 0.0, "leather"],
	"glass_dirty": [1.0, Color(0.2, 0.2, 0.2, 0.35), 0.15, 0.0, ""],
	"dirt": [4.0, Color(0.29, 0.25, 0.20), 0.95, 0.0, "dirt"],
	"concrete_floor_wet": [4.0, Color(0.21, 0.21, 0.21), 0.18, 0.0, "concrete_floor", 0.30],
	"concrete_dark_wet": [4.0, Color(0.12, 0.12, 0.12), 0.22, 0.0, "concrete_scorch", 0.35],
	"dirt_wet": [4.0, Color(0.18, 0.16, 0.13), 0.40, 0.0, "dirt", 0.55],
	"grate_wet": [1.0, Color(0.15, 0.15, 0.15), 0.30, 0.8, "grate", 0.60],
	"puddle": [1.0, Color(0.06, 0.065, 0.07), 0.03, 0.0, "", 0.10],
	# CC0 library rows (kb materials-library.md, KA-8). Folder = library key; tiles follow the code convention above.
	"concrete_panel": [4.0, Color(0.36, 0.35, 0.33), 0.8, 0.0, "concrete_panel"],
	"concrete_breach": [4.0, Color(0.30, 0.29, 0.27), 0.88, 0.0, "concrete_breach"],
	"floor_diamond": [2.0, Color(0.22, 0.22, 0.22), 0.5, 0.8, "floor_diamond"],
	"roof_membrane": [4.0, Color(0.14, 0.14, 0.14), 0.9, 0.0, "roof_membrane"],
	"asphalt_wet": [2.0, Color(0.14, 0.14, 0.14), 0.22, 0.0, "asphalt_wet", 0.85],
	"metal_rust_streaked": [2.0, Color(0.30, 0.25, 0.21), 0.8, 0.4, "metal_rust_streaked"],
	"metal_rust_plate": [4.0, Color(0.27, 0.22, 0.18), 0.85, 0.4, "metal_rust_plate"],
	"metal_rust_flaking": [2.0, Color(0.31, 0.25, 0.20), 0.75, 0.4, "metal_rust_flaking"],
	# Climbable edge strip: flat dull amber, never emissive, no texture set.
	"paint_amber_edge": [1.0, Color(0.40, 0.265, 0.06), 0.82, 0.0, ""],
	"red": [1.0, Color(0.55, 0.12, 0.12), 0.6, 0.0, ""],
	"blue": [1.0, Color(0.12, 0.25, 0.55), 0.6, 0.0, ""],
}

static var _cache: Dictionary[String, StandardMaterial3D] = {}
static var _grain: NoiseTexture2D
static var _normal: NoiseTexture2D
static var _hero_cache: Dictionary[String, StandardMaterial3D] = {}
static var _hero_grain: NoiseTexture2D
static var _hero_normal: NoiseTexture2D


static func names() -> Array:
	return SURFACES.keys() + ALIASES.keys()


static func has_set(name: String) -> bool:
	var key: String = ALIASES.get(name, name)
	if not SURFACES.has(key):
		return false
	var folder: String = SURFACES[key][4]
	return not folder.is_empty() and ResourceLoader.exists(TEXTURE_PATH % [folder, folder, "albedo"])


static func get_material(name: String) -> Material:
	var key: String = ALIASES.get(name, name)
	if not SURFACES.has(key):
		key = DEFAULT_NAME
	if not _cache.has(key):
		var row: Array = SURFACES[key]
		var tint: Color = row[1]
		if has_set(key):
			if WET_PARENTS.has(key):
				tint = textured_tint(SURFACES[WET_PARENTS[key]][1])
				tint *= Color(WET_ALBEDO, WET_ALBEDO, WET_ALBEDO)
			else:
				tint = textured_tint(tint)
		_cache[key] = _build(key, row, tint)
	return _cache[key]


## True when the surface can take a hero variant (it has a texture folder; glass, puddles and flat paints do not).
static func has_hero(name: String) -> bool:
	var key: String = ALIASES.get(name, name)
	return SURFACES.has(key) and not str(SURFACES[key][4]).is_empty()


## True when a dedicated 4096 <set>_hero folder is present for this surface.
static func has_hero_set(name: String) -> bool:
	if not has_hero(name):
		return false
	var folder: String = str(SURFACES[ALIASES.get(name, name)][4]) + HERO_SUFFIX
	return ResourceLoader.exists(TEXTURE_PATH % [folder, folder, "albedo"])


static func detail_family(name: String) -> String:
	var key: String = ALIASES.get(name, name)
	for prefix in DETAIL_FAMILIES:
		if key.begins_with(prefix):
			return DETAIL_FAMILIES[prefix]
	return "concrete"


## 1024 px per m variant of get_material (cached). Surfaces without a hero variant return the base material.
static func get_hero_material(name: String) -> Material:
	var key: String = ALIASES.get(name, name)
	if not SURFACES.has(key):
		key = DEFAULT_NAME
	if not has_hero(key):
		return get_material(key)
	if not _hero_cache.has(key):
		var base := get_material(key) as StandardMaterial3D
		var row: Array = SURFACES[key].duplicate()
		if has_hero_set(key):
			row[4] = str(row[4]) + HERO_SUFFIX
		else:
			row[0] = minf(float(row[0]), HERO_TILE_M)
		var mat := _build(key, row, base.albedo_color)
		_add_detail(mat, key)
		_hero_cache[key] = mat
	return _hero_cache[key]


static func _add_detail(mat: StandardMaterial3D, key: String) -> void:
	var family := detail_family(key)
	var detail_normal: Texture2D = null
	var path := HERO_DETAIL_PATH % [family, family]
	if ResourceLoader.exists(path):
		detail_normal = load(path) as Texture2D
	if detail_normal == null:
		if _hero_normal == null:
			_hero_normal = _make_hero_noise(true)
		detail_normal = _hero_normal
	if _hero_grain == null:
		_hero_grain = _make_hero_noise(false)
	mat.detail_enabled = true
	# MUL keeps the base colour; the detail albedo alpha sets the strength of both grain and detail normal.
	mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
	mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
	mat.detail_albedo = _hero_grain
	mat.detail_normal = detail_normal
	mat.uv2_triplanar = true
	mat.uv2_world_triplanar = true
	mat.uv2_scale = Vector3.ONE * (1.0 / HERO_DETAIL_TILE_M)


static func _make_hero_noise(as_normal: bool) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = HERO_NOISE_SEED
	noise.frequency = HERO_NOISE_FREQUENCY
	noise.fractal_octaves = 4
	var texture := NoiseTexture2D.new()
	texture.width = NOISE_SIZE * 2
	texture.height = NOISE_SIZE * 2
	texture.seamless = true
	if as_normal:
		texture.as_normal_map = true
		texture.bump_strength = HERO_BUMP_STRENGTH
	else:
		var ramp := Gradient.new()
		var low := HERO_DETAIL_LOW
		ramp.colors = PackedColorArray([Color(low, low, low, HERO_DETAIL_STRENGTH), Color(1, 1, 1, HERO_DETAIL_STRENGTH)])
		texture.color_ramp = ramp
	texture.noise = noise
	return texture


## Tint used when a real texture set is present: lerped toward white, alpha kept.
static func textured_tint(tint: Color) -> Color:
	var lit := tint.lerp(Color.WHITE, TEXTURED_TINT_LERP)
	lit.a = tint.a
	return lit


static func _texture(folder: String, suffix: String) -> Texture2D:
	if folder.is_empty():
		return null
	var path := TEXTURE_PATH % [folder, folder, suffix]
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


static func _make_noise(as_normal: bool) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.seed = NOISE_SEED
	noise.frequency = NOISE_FREQUENCY
	var texture := NoiseTexture2D.new()
	texture.width = NOISE_SIZE
	texture.height = NOISE_SIZE
	texture.seamless = true
	if as_normal:
		texture.as_normal_map = true
		texture.bump_strength = BUMP_STRENGTH
	else:
		# Keep even the darkest grain above the floor luminance minimum.
		var ramp := Gradient.new()
		ramp.colors = PackedColorArray([GRAIN_LOW, Color.WHITE])
		texture.color_ramp = ramp
	texture.noise = noise
	return texture


static func _build(key: String, row: Array, tint: Color) -> StandardMaterial3D:
	var tile_m: float = row[0]
	var roughness: float = row[2]
	var metallic: float = row[3]
	var folder: String = row[4]
	var roughness_scale: float = row[5] if row.size() > 5 else 1.0
	var mat := StandardMaterial3D.new()
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3.ONE * (1.0 / tile_m)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.albedo_color = tint
	mat.metallic = metallic
	if tint.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var albedo := _texture(folder, "albedo")
	if albedo == null:
		if _grain == null:
			_grain = _make_noise(false)
		albedo = _grain
	mat.albedo_texture = albedo

	if key == "puddle":
		mat.normal_scale = PUDDLE_NORMAL_SCALE
	else:
		var normal := _texture(folder, "normal")
		if normal == null:
			if _normal == null:
				_normal = _make_noise(true)
			normal = _normal
		mat.normal_enabled = true
		mat.normal_texture = normal

	var orm := _texture(folder, "orm")
	if orm != null:
		mat.ao_enabled = true
		mat.ao_texture = orm
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.roughness_texture = orm
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.metallic_texture = orm
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		mat.metallic = 1.0
	mat.roughness = roughness_scale if orm != null else roughness
	return mat


static func self_test() -> bool:
	for key in names():
		var mat := get_material(key) as StandardMaterial3D
		if mat == null or mat != get_material(key):
			return false
		if mat.albedo_texture == null:
			return false
		if key == "puddle":
			if mat.normal_texture != null or not is_equal_approx(mat.normal_scale, PUDDLE_NORMAL_SCALE):
				return false
		elif not mat.normal_enabled or mat.normal_texture == null:
			return false
		if key != "glass_dirty" and key != "puddle" and not key.ends_with("_wet") and mat.roughness < MIN_ROUGHNESS:
			return false
		if ALIASES.has(key) and mat != get_material(ALIASES[key]):
			return false
		var row_key: String = ALIASES.get(key, key)
		var base_tint: Color = SURFACES[row_key][1]
		var want: Color = textured_tint(base_tint) if has_set(key) else base_tint
		if WET_PARENTS.has(row_key) and has_set(key):
			var dry := get_material(WET_PARENTS[row_key]) as StandardMaterial3D
			want = dry.albedo_color * WET_ALBEDO
			want.a = dry.albedo_color.a
		if not mat.albedo_color.is_equal_approx(want):
			return false
		if mat.emission_enabled:
			return false
	var floor_mat := get_material("concrete_floor") as StandardMaterial3D
	var wet_floor := get_material("concrete_floor_wet") as StandardMaterial3D
	if wet_floor.albedo_color.get_luminance() >= floor_mat.albedo_color.get_luminance():
		return false
	if (floor_mat.albedo_color * GRAIN_LOW).get_luminance() < MIN_FLOOR_LUMA:
		return false
	if textured_tint(Color(0.2, 0.2, 0.2)).get_luminance() <= Color(0.2, 0.2, 0.2).get_luminance():
		return false
	for key in ["concrete_wall", "concrete_floor_wet", "metal_painted"]:
		var hero := get_hero_material(key) as StandardMaterial3D
		var plain := get_material(key) as StandardMaterial3D
		if hero == null or hero == plain or hero != get_hero_material(key) or not hero.detail_enabled:
			return false
		if not hero.albedo_color.is_equal_approx(plain.albedo_color) or hero.emission_enabled:
			return false
		if not has_hero_set(key) and hero.uv1_scale.x < 1.0 / HERO_TILE_M - 0.001:
			return false
	if get_hero_material("puddle") != get_material("puddle"):
		return false
	return get_material("") == get_material(DEFAULT_NAME) and not has_set("")
