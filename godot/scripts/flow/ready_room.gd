extends Node3D
## KINETIC ready room (rerouted job c53, inbox M13): the first person staging room the game boots into. Built in code.
## A dim steel and concrete room about 8 x 4 x 3 m in the locked concept look (docs/kb/concept/, 00-vision): concrete
## floor and walls with white panels, a bench, a row of lockers, a rack with two weapons from game/weapon_models.gd, a
## dark wall screen, a rain window with a dusk skyline glow, a red strip light on the west wall and a blue one on the
## east wall, a few dust motes and soft fog.
##
## The camera (fov 75) looks down about 35 degrees at the raised left forearm. The tablet_rig (ready_room_mode) holds the
## tablet up at the same framing as in game, and its device shows a TabletUI in mode "main" with main_menu as the root
## (page_registry.gd registers the pages when it exists, else main_menu alone and placeholders). Mouse look is off: the
## OS cursor drives the tablet through tablet_device.forward_mouse, and the camera follows the cursor by 2 degrees at
## most. Fades in from black over 0.5 s.
##
## API: var camera: Camera3D, var rig (tablet_rig), var ui (tablet_ui), func fade_alpha() -> float,
## signal action_requested(action_id, args) (re-emitted from the TabletUI; game_flow listens).
## Joins group "ready_room".

const TabletRig = preload("res://scripts/tablet/tablet_rig.gd")
const TabletUI = preload("res://scripts/tablet/tablet_ui.gd")
const DuetMaterials = preload("res://scripts/game/duet_materials.gd")
const REGISTRY_PATH := "res://scripts/tablet/page_registry.gd"
const MAIN_MENU_PATH := "res://scripts/tablet/page_main_menu.gd"
const WEAPON_MODELS_PATH := "res://scripts/game/weapon_models.gd"
const SKYLINE_PATH := "res://scripts/hub/skyline_backdrop.gd"

const ROOM := Vector3(8.0, 3.0, 4.0)           ## width (x), height (y), depth (z)
const CAMERA_FOV := 75.0
const CAMERA_PITCH := -35.0
const CAMERA_POS := Vector3(0.0, 1.62, 0.9)
const PARALLAX_DEG := 2.0
const FADE_TIME := 0.5

signal action_requested(action_id: String, args: Dictionary)

var camera: Camera3D
var pivot: Node3D
var rig: Node3D
var ui: Control
var team := ""
var _fade_layer: CanvasLayer
var _fade: ColorRect
var _fade_t := 0.0
var _parallax := Vector2.ZERO
var _mats: Dictionary = {}


func _init() -> void:
	name = "ReadyRoom"
	add_to_group("ready_room")


func _ready() -> void:
	_build_environment()
	_build_room()
	_build_props()
	_build_lights()
	_build_dust()
	_build_camera()
	_build_tablet()
	_build_fade()
	if DisplayServer.get_name() != "headless":
		QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _process(delta: float) -> void:
	if _fade_t < FADE_TIME:
		_fade_t = minf(_fade_t + delta, FADE_TIME)
		_fade.color.a = 1.0 - _fade_t / FADE_TIME
		_fade.visible = _fade.color.a > 0.001
	# Parallax: ease toward the cursor offset, 2 degrees at most.
	var vp := get_viewport()
	if vp != null:
		var vs := vp.get_visible_rect().size
		if vs.x > 0.0 and vs.y > 0.0:
			var m := (vp.get_mouse_position() / vs - Vector2(0.5, 0.5)) * 2.0
			m = m.clamp(Vector2(-1, -1), Vector2(1, 1))
			_parallax = _parallax.lerp(m, clampf(delta * 4.0, 0.0, 1.0))
			pivot.rotation_degrees = Vector3(-_parallax.y * PARALLAX_DEG, -_parallax.x * PARALLAX_DEG, 0.0)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse and rig != null:
		var dev: Node = rig.get("device")
		if dev != null and dev.has_method("forward_mouse"):
			if dev.call("forward_mouse", camera, event):
				get_viewport().set_input_as_handled()


func fade_alpha() -> float:
	return _fade.color.a if _fade != null else 0.0


# --- Tablet ---

func _build_tablet() -> void:
	rig = TabletRig.new()
	add_child(rig)
	rig.call("set_team", team)
	rig.call("attach_to_camera", camera)
	rig.set("ready_room_mode", true)
	var dev: Node = rig.get("device")
	dev.call("set_active", true)
	ui = TabletUI.new()
	ui.set("mode", "main")
	(dev.get("ui_root") as Control).add_child(ui)
	register_pages(ui)
	ui.call("reset_to", "main_menu")
	ui.connect("action_requested", _on_ui_action)


## Registers the tablet pages: page_registry.gd register_all(ui) when it exists, else main_menu only.
static func register_pages(tablet_ui: Control) -> void:
	if ResourceLoader.exists(REGISTRY_PATH):
		var s: Variant = load(REGISTRY_PATH)
		if s is Script:
			for m in (s as Script).get_script_method_list():
				if str(m["name"]) == "register_all":
					(s as Script).call("register_all", tablet_ui)
					return
	tablet_ui.call("register_page", "main_menu", MAIN_MENU_PATH)


func _on_ui_action(action_id: String, args: Dictionary) -> void:
	action_requested.emit(action_id, args)


# --- Room ---

func _mat(kind: String) -> StandardMaterial3D:
	if _mats.has(kind):
		return _mats[kind]
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	match kind:
		"concrete":
			m.albedo_color = Color("#5d5e5b")
			m.roughness = 0.92
		"panel":
			m.albedo_color = Color("#d3d4d0")
			m.roughness = 0.55
		"steel":
			m.albedo_color = Color("#3a3d42")
			m.metallic = 0.85
			m.roughness = 0.38
		"dark":
			m.albedo_color = Color("#16171a")
			m.roughness = 0.6
		"screen":
			m.albedo_color = Color("#06090d")
			m.roughness = 0.08
			m.metallic = 0.2
		"window":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1, 1, 1)
			m.albedo_texture = _dusk_texture()
		"glass":
			m.albedo_color = Color(0.05, 0.07, 0.09, 0.25)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.05
			m.metallic = 0.3
		"strip_red", "strip_blue":
			var c := DuetMaterials.TEAM_RED if kind == "strip_red" else DuetMaterials.TEAM_BLUE
			m.albedo_color = c
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = 3.0
	m.set_meta("ready_room_kind", kind)
	_mats[kind] = m
	return m


## A vertical dusk gradient with a faint skyline band, for the rain window when no skyline_backdrop exists.
func _dusk_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.62, 0.7, 1.0])
	g.colors = PackedColorArray([Color("#0b1020"), Color("#2a2340"), Color("#7a3a4a"), Color("#1a1c26"),
		Color("#0a0b10")])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0, 1)
	t.width = 8
	t.height = 128
	return t


func _box(n: String, size: Vector3, pos: Vector3, kind: String, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = n
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = _mat(kind)
	(parent if parent != null else self).add_child(mi)
	return mi


func _build_room() -> void:
	var w := ROOM.x
	var h := ROOM.y
	var d := ROOM.z
	var room := Node3D.new()
	room.name = "Room"
	add_child(room)
	_box("Floor", Vector3(w, 0.1, d), Vector3(0, -0.05, 0), "concrete", room)
	_box("Ceiling", Vector3(w, 0.1, d), Vector3(0, h + 0.05, 0), "concrete", room)
	_box("WallWest", Vector3(0.1, h, d), Vector3(-w * 0.5 - 0.05, h * 0.5, 0), "concrete", room)
	_box("WallEast", Vector3(0.1, h, d), Vector3(w * 0.5 + 0.05, h * 0.5, 0), "concrete", room)
	_box("WallSouth", Vector3(w, h, 0.1), Vector3(0, h * 0.5, d * 0.5 + 0.05), "concrete", room)
	# North wall with a window opening (2.4 x 1.1 m, sill at 1.1 m).
	var win := Vector2(2.4, 1.1)
	var sill := 1.1
	var zn := -d * 0.5 - 0.05
	_box("WallNorthLow", Vector3(w, sill, 0.1), Vector3(0, sill * 0.5, zn), "concrete", room)
	_box("WallNorthHigh", Vector3(w, h - sill - win.y, 0.1), Vector3(0, (h + sill + win.y) * 0.5, zn), "concrete", room)
	var side := (w - win.x) * 0.5
	_box("WallNorthL", Vector3(side, win.y, 0.1), Vector3(-(win.x + side) * 0.5, sill + win.y * 0.5, zn), "concrete", room)
	_box("WallNorthR", Vector3(side, win.y, 0.1), Vector3((win.x + side) * 0.5, sill + win.y * 0.5, zn), "concrete", room)
	_box("WindowGlass", Vector3(win.x, win.y, 0.01), Vector3(0, sill + win.y * 0.5, zn), "glass", room)
	if not _skyline(room):
		var sky := MeshInstance3D.new()
		sky.name = "DuskGlow"
		var q := QuadMesh.new()
		q.size = Vector2(win.x * 2.2, win.y * 2.0)
		sky.mesh = q
		sky.position = Vector3(0, sill + win.y * 0.5, zn - 1.5)
		sky.material_override = _mat("window")
		room.add_child(sky)
	# White wall panels along the south and side walls, a ceiling light bar.
	for i in 5:
		var x := -3.2 + i * 1.6
		_box("PanelS%d" % i, Vector3(1.4, 1.8, 0.03), Vector3(x, 1.4, d * 0.5 - 0.02), "panel", room)
	for sx in [-1.0, 1.0]:
		for i in 2:
			_box("PanelSide", Vector3(0.03, 1.8, 1.4), Vector3(sx * (w * 0.5 - 0.02), 1.4, -0.9 + i * 1.8), "panel", room)
	_box("CeilingBar", Vector3(3.0, 0.05, 0.12), Vector3(0, h - 0.03, 0), "steel", room)


## Instances skyline_backdrop.gd behind the window when that part exists. Returns true when it did.
func _skyline(room: Node3D) -> bool:
	if not ResourceLoader.exists(SKYLINE_PATH):
		return false
	var s: Variant = load(SKYLINE_PATH)
	if not (s is Script) or not (s as Script).can_instantiate():
		return false
	var n: Variant = (s as Script).new()
	if n is Node3D:
		(n as Node3D).position = Vector3(0, 0, -ROOM.z * 0.5 - 2.0)
		room.add_child(n)
		return true
	if n is Node:
		(n as Node).free()
	return false


func _build_props() -> void:
	var props := Node3D.new()
	props.name = "Props"
	add_child(props)
	# Bench in front of the lockers.
	_box("BenchTop", Vector3(2.2, 0.06, 0.4), Vector3(-1.4, 0.46, 1.2), "steel", props)
	for sx in [-0.95, 0.95]:
		_box("BenchLeg", Vector3(0.05, 0.43, 0.32), Vector3(-1.4 + sx, 0.215, 1.2), "steel", props)
	# Lockers along the south wall.
	for i in 6:
		var x := -3.4 + i * 0.52
		var lk := _box("Locker%d" % i, Vector3(0.5, 1.9, 0.5), Vector3(x, 0.95, ROOM.z * 0.5 - 0.3), "steel", props)
		_box("Vent", Vector3(0.3, 0.12, 0.01), Vector3(0, 0.7, -0.255), "dark", lk)
		_box("Handle", Vector3(0.02, 0.14, 0.02), Vector3(0.18, 0.05, -0.26), "dark", lk)
	# Weapon rack on the east side with two weapons.
	var rack := _box("Rack", Vector3(0.08, 1.4, 1.4), Vector3(ROOM.x * 0.5 - 0.6, 1.2, -0.6), "steel", props)
	_rack_weapons(rack)
	# Wall screen on the west wall.
	_box("WallScreen", Vector3(0.04, 0.9, 1.6), Vector3(-ROOM.x * 0.5 + 0.04, 1.7, -0.4), "screen", props)


func _rack_weapons(rack: Node3D) -> void:
	if not ResourceLoader.exists(WEAPON_MODELS_PATH):
		return
	var s: Variant = load(WEAPON_MODELS_PATH)
	if not (s is Script):
		return
	var wm: Object = (s as Script).new()
	var ids := ["carbine", "marksman"]
	for i in ids.size():
		var w: Variant = wm.call("build_weapon", ids[i], "")
		if w is Node3D:
			var n := w as Node3D
			# Barrel up, resting against the rack.
			n.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-80)).rotated(Vector3.UP, deg_to_rad(-90)),
				Vector3(-0.1, -0.35, -0.35 + i * 0.7))
			rack.add_child(n)


func _build_lights() -> void:
	var lights := Node3D.new()
	lights.name = "Lights"
	add_child(lights)
	for side in [-1.0, 1.0]:
		var red: bool = side < 0.0
		var x: float = side * (ROOM.x * 0.5 - 0.05)
		_box("Strip" + ("West" if red else "East"), Vector3(0.03, 0.04, ROOM.z * 0.9), Vector3(x, 2.6, 0),
			"strip_red" if red else "strip_blue", lights)
		var l := OmniLight3D.new()
		l.name = "Light" + ("West" if red else "East")
		l.light_color = DuetMaterials.TEAM_RED if red else DuetMaterials.TEAM_BLUE
		l.light_energy = 2.2
		l.omni_range = 5.5
		l.position = Vector3(x - side * 0.3, 2.4, 0)
		l.shadow_enabled = true
		lights.add_child(l)
	# Cool dusk light through the window and a dim overhead fill.
	var win := SpotLight3D.new()
	win.name = "WindowLight"
	win.light_color = Color("#8fa6d8")
	win.light_energy = 1.6
	win.spot_range = 7.0
	win.spot_angle = 50.0
	win.position = Vector3(0, 2.2, -ROOM.z * 0.5 - 0.5)
	win.rotation_degrees = Vector3(-25, 0, 0)
	win.shadow_enabled = true
	win.light_volumetric_fog_energy = 2.0
	lights.add_child(win)
	var fill := OmniLight3D.new()
	fill.name = "Fill"
	fill.light_color = Color("#d8dce6")
	fill.light_energy = 0.35
	fill.omni_range = 6.0
	fill.position = Vector3(0, ROOM.y - 0.2, 0)
	lights.add_child(fill)


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#07080b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#20242e")
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color("#2a2f3a")
	env.fog_density = 0.015
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.025
	env.volumetric_fog_albedo = Color("#c9d0de")
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.name = "ReadyRoomEnvironment"
	we.environment = env
	add_child(we)


func _build_dust() -> void:
	var p := CPUParticles3D.new()
	p.name = "Dust"
	p.amount = 60
	p.lifetime = 8.0
	p.preprocess = 8.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(2.5, 1.2, 1.6)
	p.position = Vector3(0, 1.5, -0.3)
	p.gravity = Vector3(0, -0.005, 0)
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.03
	p.direction = Vector3(0.3, 0.1, 0)
	p.spread = 180.0
	var q := QuadMesh.new()
	q.size = Vector2(0.006, 0.006)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.85, 0.88, 0.95, 0.35)
	q.material = m
	p.mesh = q
	add_child(p)


func _build_camera() -> void:
	pivot = Node3D.new()
	pivot.name = "CameraPivot"
	pivot.position = CAMERA_POS
	add_child(pivot)
	var tilt := Node3D.new()
	tilt.name = "Tilt"
	tilt.rotation_degrees = Vector3(CAMERA_PITCH, 0, 0)
	pivot.add_child(tilt)
	camera = Camera3D.new()
	camera.name = "ReadyRoomCamera"
	camera.fov = CAMERA_FOV
	camera.near = 0.03
	tilt.add_child(camera)
	camera.current = true


func _build_fade() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.name = "Fade"
	_fade_layer.layer = 90
	add_child(_fade_layer)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade)
