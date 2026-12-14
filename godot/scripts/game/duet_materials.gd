extends RefCounted
## KINETIC realistic PBR materials for Duet's soldiers, first person arms and weapons, matched to the locked concept
## (docs/kb/concept/): matte black layered armor, woven ballistic fabric, rubberized gloves and boots, a glossy dark
## visor with a thin emissive slit, thin emissive team trim, worn black polymer and cerakote with scuffed edges,
## machined aluminum rails and a scratched steel blade. Everything is built in code (no image files): the woven
## normal, the scuff mask and the grain come from small generated images and noise.
##
## Lighting: these materials expect the arena's realistic lighting (GI with soft bounce, reflection probes or SSR).
## They are mostly dark and rough, so they read through their edges, the scuffs and the team light, not through
## their albedo. See godot/docs/duet-architecture.md, "How Duet materials are lit".
##
## Use:
##   const DuetMaterials = preload("res://scripts/game/duet_materials.gd")
##   var m := DuetMaterials.make("armor_plate", "red")
##   DuetMaterials.apply(existing_material, "fabric", "")   # rewrites an existing StandardMaterial3D in place
##
## Realism rules (docs/kb/modeling-reference.md, inbox M8): matte and honestly worn, restrained palette, team colour
## as painted bands (shoulders, helmet, carrier edge, forearm sleeve), and at most one thin emissive accent per item
## (the visor slit on a soldier, the sight dot on a weapon).
##
## Kinds: armor_plate, armor_dark, fabric, webbing, rubber, glove, boot, visor, team_band, trim, accent, metal,
## weapon_polymer, cerakote, aluminum, blade, grip, glass, sight_dot.
## When godot/scripts/visual/soldier_materials.gd (soldier and body kinds) or godot/scripts/visual/weapon_material.gd
## (weapon kinds) exists and has apply(mat, kind, team) -> bool, that script gets the first go and these presets are
## the fallback.

const MeshKitRef = preload("res://scripts/game/mesh_kit.gd")

const SOLDIER_MATERIALS_PATH := "res://scripts/visual/soldier_materials.gd"
const WEAPON_MATERIAL_PATH := "res://scripts/visual/weapon_material.gd"

## Locked concept palette (docs/kb/concept/README.md, soldiers).
const PLATE := Color("#2C2C31")
const DEEP := Color("#111214")
const FABRIC := Color("#1C1E21")
## Neutral base from the modeling reference: charcoal fatigues and the plate carrier.
const FATIGUES := Color("#3B3C39")
const CARRIER := Color("#4E4C44")
## Team bands with no team: the plain light bands of the player turnaround.
const BAND_NONE := Color("#B4B6B7")
const LIGHT := Color("#35373D")
const WARM := Color("#272122")
const TEAM_RED := Color("#E3262E")
const TEAM_BLUE := Color("#2E7DFF")
const TEAM_NONE := Color(0.75, 0.82, 0.9)
const UI_CYAN := Color("#3FD4FF")

const SOLDIER_KINDS: Array[String] = ["armor_plate", "armor_dark", "fabric", "webbing", "rubber", "glove", "boot",
	"visor", "team_band", "trim", "accent"]
const WEAPON_KINDS: Array[String] = ["metal", "weapon_polymer", "cerakote", "aluminum", "blade", "grip", "glass",
	"sight_dot"]

## Soldier body material keys (game/soldier_body.gd material(kind)) to Duet kinds.
const BODY_KIND_MAP := {
	"fabric": "fabric", "webbing": "webbing", "rubber": "rubber", "armor": "armor_plate", "dark": "armor_dark",
	"metal": "metal", "visor": "visor", "strip": "team_band", "accent": "accent",
}

## Emission strength of a single thin trim accent, and of the visor slit (the soldier's one accent).
const TRIM_ENERGY := 3.2
const VISOR_GLOW := 0.35
## Team bands are matte paint: the team colour a little darker, so it reads as paint and not as light.
const BAND_DARKEN := 0.18
## Scuffed edge colour (worn polymer and cerakote show a lighter grey where they rub).
const WEAR_COLOR := Color("#5A5D63")
## Rim pass defaults: a faint team coloured fresnel added on top (blend add, unshaded).
const RIM_POWER := 3.0

const RIM_SHADER_CODE := """shader_type spatial;
render_mode blend_add, unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 rim_color : source_color = vec4(1.0);
uniform float strength = 0.2;
uniform float power = 3.0;
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), power);
	ALBEDO = rim_color.rgb * f * strength;
}
"""

static var _woven: ImageTexture = null
static var _grain: NoiseTexture2D = null
static var _scuff: NoiseTexture2D = null
static var _wear_albedo: Dictionary = {}
static var _rim_shader: Shader = null
static var _external: Dictionary = {}


static func team_color(team: String) -> Color:
	if team == "red":
		return TEAM_RED
	if team == "blue":
		return TEAM_BLUE
	return TEAM_NONE


## The matte paint colour of a team band.
static func band_color(team: String) -> Color:
	if team == "red" or team == "blue":
		return team_color(team).darkened(BAND_DARKEN)
	return BAND_NONE


static func kinds() -> Array[String]:
	var out: Array[String] = []
	out.append_array(SOLDIER_KINDS)
	out.append_array(WEAPON_KINDS)
	return out


## A new material of that kind.
static func make(kind: String, team: String = "") -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	apply(m, kind, team)
	return m


## Rewrites m in place to the preset for kind (owners keep their reference, so their own team code still finds it).
## Returns false for an unknown kind (m is left alone).
static func apply(m: StandardMaterial3D, kind: String, team: String = "") -> bool:
	if m == null or not kinds().has(kind):
		return false
	var ext := _external_script(WEAPON_MATERIAL_PATH if WEAPON_KINDS.has(kind) else SOLDIER_MATERIALS_PATH)
	if ext != null and _has_static(ext, "apply"):
		var done: Variant = ext.call("apply", m, kind, team)
		if done is bool and done:
			m.set_meta("duet_kind", kind)
			return true
	_reset(m)
	match kind:
		"armor_plate":
			# Matte black polymer plates with scuffed edges.
			m.albedo_color = PLATE
			m.roughness = 0.66
			m.roughness_texture = _noise_rough()
			_add_wear(m, 0.35)
			m.uv1_scale = Vector3(2.5, 2.5, 2.5)
		"armor_dark":
			m.albedo_color = DEEP
			m.roughness = 0.6
			m.roughness_texture = _noise_rough()
			_add_wear(m, 0.25)
			m.uv1_scale = Vector3(3, 3, 3)
		"fabric":
			# Ballistic fabric: woven normal, very rough, a little sheen at grazing angles.
			m.albedo_color = FATIGUES
			m.roughness = 0.92
			m.normal_enabled = true
			m.normal_texture = woven_normal()
			m.normal_scale = 0.55
			m.uv1_scale = Vector3(22, 22, 22)
			m.rim_enabled = true
			m.rim = 0.12
			m.rim_tint = 0.6
		"webbing":
			m.albedo_color = CARRIER
			m.roughness = 0.9
			m.normal_enabled = true
			m.normal_texture = woven_normal()
			m.normal_scale = 0.8
			m.uv1_scale = Vector3(34, 34, 34)
		"rubber", "glove", "boot":
			# Rubberized gloves and boots: near black, fine grain.
			m.albedo_color = Color("#0F1011") if kind != "boot" else Color("#141416")
			m.roughness = 0.8 if kind == "glove" else 0.86
			m.normal_enabled = true
			m.normal_texture = grain_normal()
			m.normal_scale = 0.3
			m.uv1_scale = Vector3(8, 8, 8)
			if kind == "boot":
				_add_wear(m, 0.2)
		"visor":
			# Glossy dark visor with a faint team glow (the slit carries a trim strip of its own).
			m.albedo_color = Color("#08090A")
			m.metallic = 0.2
			m.roughness = 0.07
			m.clearcoat_enabled = true
			m.clearcoat = 1.0
			m.clearcoat_roughness = 0.04
			m.emission_enabled = true
			m.emission = team_color(team) * VISOR_GLOW
			m.emission_energy_multiplier = 1.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"team_band":
			# Painted team bands (shoulders, helmet, carrier edge, forearm sleeve): matte, worn, not glowing.
			m.albedo_color = band_color(team)
			m.roughness = 0.62
			m.roughness_texture = _noise_rough()
			_add_wear(m, 0.3)
			m.uv1_scale = Vector3(3, 3, 3)
		"trim":
			# One thin emissive team accent.
			var c := team_color(team)
			m.albedo_color = c
			m.roughness = 0.35
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = TRIM_ENERGY
		"accent":
			# Painted team colour on small parts (not glowing).
			m.albedo_color = team_color(team).darkened(0.35) if team != "" else LIGHT
			m.roughness = 0.55
			m.roughness_texture = _noise_rough()
			_add_wear(m, 0.3)
		"metal", "cerakote":
			m.albedo_color = Color(0.30, 0.31, 0.32)
			m.metallic = 0.35
			m.roughness = 0.55
			m.roughness_texture = _noise_rough()
			_add_wear(m, 0.45)
			m.uv1_scale = Vector3(4, 4, 4)
		"weapon_polymer":
			m.albedo_color = Color(0.24, 0.25, 0.26)
			m.roughness = 0.62
			m.roughness_texture = _noise_rough()
			_add_wear(m, 0.4)
			m.uv1_scale = Vector3(4, 4, 4)
		"aluminum":
			m.albedo_color = LIGHT
			m.metallic = 0.9
			m.roughness = 0.34
			m.roughness_texture = _noise_rough()
			_add_wear(m, 0.3)
			m.uv1_scale = Vector3(6, 6, 6)
		"blade":
			# Scratched steel: brushed along the blade.
			m.albedo_color = Color("#8A8D91")
			m.metallic = 1.0
			m.roughness = 0.28
			m.roughness_texture = _noise_rough()
			m.anisotropy_enabled = true
			m.anisotropy = 0.6
			m.uv1_scale = Vector3(10, 10, 10)
		"grip":
			m.albedo_color = Color("#0E0F10")
			m.roughness = 0.9
			m.normal_enabled = true
			m.normal_texture = grain_normal()
			m.normal_scale = 0.5
			m.uv1_scale = Vector3(12, 12, 12)
		"glass":
			m.albedo_color = Color(0.04, 0.06, 0.07, 0.3)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.metallic = 0.3
			m.roughness = 0.03
		"sight_dot":
			# A subtle team accent (rerouted c95): the team colour, red when there is no team.
			var dot := TEAM_BLUE if team == "blue" else TEAM_RED
			m.albedo_color = dot
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.emission_enabled = true
			m.emission = dot
			m.emission_energy_multiplier = 4.0
	m.set_meta("duet_kind", kind)
	return true


## Rewrites every material of a soldier body (game/soldier_body.gd) in place for team. Bodies cull both sides on
## their open shells, so that is kept. Returns how many materials changed.
static func shade_soldier(body: Node, team: String) -> int:
	if body == null or not body.has_method("material"):
		return 0
	var n := 0
	for key in BODY_KIND_MAP:
		var m: Variant = body.call("material", key)
		if m is StandardMaterial3D:
			var sm: StandardMaterial3D = m
			var cull := sm.cull_mode
			if apply(sm, str(BODY_KIND_MAP[key]), team):
				sm.cull_mode = cull
				n += 1
	return n


## Puts a faint team coloured fresnel pass on m (strength 0 removes it). Returns the pass (null when removed).
static func set_rim(m: Material, team: String, strength: float) -> ShaderMaterial:
	if m == null:
		return null
	if strength <= 0.0:
		if m.next_pass != null and m.next_pass.has_meta("duet_rim"):
			m.next_pass = null
		return null
	var rim: ShaderMaterial = null
	if m.next_pass is ShaderMaterial and m.next_pass.has_meta("duet_rim"):
		rim = m.next_pass
	else:
		rim = ShaderMaterial.new()
		rim.shader = rim_shader()
		rim.set_meta("duet_rim", true)
		m.next_pass = rim
	rim.set_shader_parameter("rim_color", team_color(team))
	rim.set_shader_parameter("strength", strength)
	rim.set_shader_parameter("power", RIM_POWER)
	return rim


static func rim_shader() -> Shader:
	if _rim_shader == null:
		_rim_shader = Shader.new()
		_rim_shader.code = RIM_SHADER_CODE
	return _rim_shader


## Woven ballistic fabric normal map: a 64 x 64 basket weave height field turned into a normal map, tiling.
static func woven_normal() -> ImageTexture:
	if _woven == null:
		var n := 64
		var cell := 8
		var img := Image.create(n, n, false, Image.FORMAT_RF)
		for y in n:
			for x in n:
				var cx := floori(float(x) / float(cell))
				var cy := floori(float(y) / float(cell))
				var fx := float(x % cell) / float(cell)
				var fy := float(y % cell) / float(cell)
				# Warp threads run along y on even cells, weft along x on odd cells (over and under).
				var warp := (cx + cy) % 2 == 0
				var across := fx if warp else fy
				var along := fy if warp else fx
				var h := sin(across * PI) * (0.75 + 0.25 * sin(along * PI))
				img.set_pixel(x, y, Color(h, 0, 0))
		img.convert(Image.FORMAT_RGBA8)
		img.bump_map_to_normal_map(3.0)
		img.generate_mipmaps()
		_woven = ImageTexture.create_from_image(img)
	return _woven


## Fine rubber and grip grain (noise normal).
static func grain_normal() -> NoiseTexture2D:
	if _grain == null:
		var n := FastNoiseLite.new()
		n.frequency = 0.35
		n.fractal_octaves = 2
		var t := NoiseTexture2D.new()
		t.width = 128
		t.height = 128
		t.seamless = true
		t.as_normal_map = true
		t.bump_strength = 1.5
		t.noise = n
		_grain = t
	return _grain


## Sparse scuff mask: mostly black with thin bright worn patches (sharp gradient on cellular noise).
static func scuff_mask() -> NoiseTexture2D:
	if _scuff == null:
		var n := FastNoiseLite.new()
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
		n.frequency = 0.05
		n.fractal_octaves = 2
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.08, 0.16, 1.0])
		g.colors = PackedColorArray([Color.WHITE, Color(0.4, 0.4, 0.4), Color.BLACK, Color.BLACK])
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.noise = n
		t.color_ramp = g
		_scuff = t
	return _scuff


## The colour the scuffs show: the base pulled toward WEAR_COLOR by amount (0 none, 1 full wear grey).
static func wear_albedo(base: Color, amount: float) -> ImageTexture:
	var c := base.lerp(WEAR_COLOR, clampf(amount, 0.0, 1.0))
	var key := c.to_html(false)
	if not _wear_albedo.has(key):
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(c)
		_wear_albedo[key] = ImageTexture.create_from_image(img)
	return _wear_albedo[key]


static func _noise_rough() -> NoiseTexture2D:
	return MeshKitRef.detail_roughness()


## Scuffed edges: the scuff mask blends a lighter worn grey over the base. amount is how far the scuffs pull toward
## the wear grey. Call after albedo_color is set.
static func _add_wear(m: StandardMaterial3D, amount: float) -> void:
	m.detail_enabled = true
	m.detail_mask = scuff_mask()
	m.detail_albedo = wear_albedo(m.albedo_color, amount)
	m.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	m.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	m.set_meta("duet_wear", amount)


static func _reset(m: StandardMaterial3D) -> void:
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.metallic = 0.0
	m.metallic_specular = 0.5
	m.roughness = 0.6
	m.roughness_texture = null
	m.normal_enabled = false
	m.normal_texture = null
	m.emission_enabled = false
	m.clearcoat_enabled = false
	m.rim_enabled = false
	m.anisotropy_enabled = false
	m.detail_enabled = false
	m.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.uv1_scale = Vector3.ONE


static func _has_static(s: Script, method: String) -> bool:
	for d in s.get_script_method_list():
		if str((d as Dictionary).get("name", "")) == method:
			return true
	return false


static func _external_script(path: String) -> Script:
	if not _external.has(path):
		_external[path] = load(path) if ResourceLoader.exists(path) else null
	return _external[path]

