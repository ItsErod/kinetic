extends Node3D
## Common hangar and west lounge. Furniture fronts face local +Z.

const STEEL := Color(0.16, 0.16, 0.17)
const BLACK := Color(0.045, 0.045, 0.05)
const CONCRETE := Color(0.36, 0.36, 0.35)
const OLIVE := Color(0.30, 0.31, 0.27)
const WOOD := Color(0.30, 0.23, 0.16)
const LEATHER := Color(0.22, 0.15, 0.1)
const RUG := Color(0.28, 0.14, 0.12)
const TABLE := Color(0.2, 0.22, 0.24)
const RED := Color(0.69, 0.16, 0.16)
const BLUE := Color(0.18, 0.44, 0.82)
const AMBER := Color(1.0, 0.72, 0.35)
const WARM := Color(0.85, 0.78, 0.63)
const DAY := Color(0.84, 0.82, 0.77)
const PAPER := Color(0.57, 0.54, 0.47)
const SHAFT_HEIGHT := 9.0
const SHAFT_ANGLE := 18.0
const SHAFT_ALPHA := 0.04
const DAY_ENERGY := 5.0
const FOG_ENERGY := 2.0
const STRIP_ENERGY := 0.75
const STRIP_RANGE := 10.0
const LAMP_ENERGY := 1.0
const LAMP_RANGE := 7.0
const BLUE_ENERGY := 0.7
const BLUE_RANGE := 4.0
const GLOW := 1.4
const TV_INTERVAL := 0.5
const TV_SIZE := Vector2i(96, 54)
const TV_GLOW := 0.42
const STATIC_MIN := 0.52
const STATIC_MAX := 0.65
const LOCKERS := 10
const LIGHT_LIMIT := 8

var _materials: Dictionary = {}
var _props := 0
var _lights := 0
var _rng := RandomNumberGenerator.new()
var _noise: Image
var _texture: ImageTexture
var _elapsed := 0.0


func _ready() -> void:
	_rng.seed = 405
	_noise = Image.create_empty(TV_SIZE.x, TV_SIZE.y, false, Image.FORMAT_L8)
	_refresh_static()
	_hangar()
	_clerestory()
	_lounge()
	print("ROOM_SOCIAL props=%d lights=%d" % [_props, _lights])


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= TV_INTERVAL:
		_elapsed = fmod(_elapsed, TV_INTERVAL)
		_refresh_static()


func _refresh_static() -> void:
	for y in TV_SIZE.y:
		for x in TV_SIZE.x:
			var value := _rng.randf_range(STATIC_MIN, STATIC_MAX)
			_noise.set_pixel(x, y, Color(value, value, value))
	if _texture == null:
		_texture = ImageTexture.create_from_image(_noise)
	else:
		_texture.update(_noise)


func _prop(label: String, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var item := Node3D.new()
	item.name = label
	item.position = pos
	item.rotation.y = deg_to_rad(yaw)
	add_child(item, true)
	_props += 1
	return item


func _material(color: Color, surface: String, glow: float) -> StandardMaterial3D:
	var key := [color, surface, glow]
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.uv1_triplanar = true
	mat.roughness = 0.95 if surface == "fabric_tech" else 0.82
	if surface == "leather_worn":
		mat.roughness = 0.63
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	if surface == "tv_static":
		mat.albedo_texture = _texture
		mat.emission_texture = _texture
		mat.uv1_scale = Vector3(1.0 / 2.4, 1.0 / 1.35, 1.0)
	_materials[key] = mat
	return mat


func _mesh(parent: Node3D, pos: Vector3, mesh: Mesh, color: Color, surface: String, glow: float = 0.0) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	part.material_override = _material(color, surface, glow)
	part.set_meta("surface", surface)
	if color.a < 1.0 or glow > 0.0:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color = STEEL, surface: String = "metal_painted", glow: float = 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(parent, pos, mesh, color, surface, glow)


func _round(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color, surface: String = "metal_stained") -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	return _mesh(parent, pos, mesh, color, surface)


func _rod(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color, surface: String) -> void:
	var rod := _round(parent, (a + b) * 0.5, radius, a.distance_to(b), color, surface)
	rod.quaternion = Quaternion(Vector3.UP, a.direction_to(b))


func _solid(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.position = pos
	body.add_child(col)
	parent.add_child(body)


func _omni(pos: Vector3, color: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	add_child(light)
	_lights += 1


func _hangar() -> void:
	var rug := _prop("FadedRug", Vector3(0, 0.012, 20))
	_box(rug, Vector3.ZERO, Vector3(12, 0.024, 8), RUG, "fabric_tech")
	for side in [-1, 1]:
		_box(rug, Vector3(5.8 * side, 0.013, 0), Vector3(0.1, 0.003, 7.7), WOOD, "fabric_tech")
		_box(rug, Vector3(0, 0.013, 3.8 * side), Vector3(11.5, 0.003, 0.1), WOOD, "fabric_tech")
	# A U on the west half leaves the central six metres open.
	_sofa(Vector3(-5.45, 0.024, 20), 90)
	_sofa(Vector3(-4.45, 0.024, 17.85), 0)
	_sofa(Vector3(-4.45, 0.024, 22.15), 180)
	_ping_pong()
	_lockers()
	_vending()
	_red_panel()
	var pillar := _prop("TVPillar", Vector3(-5, 0, 27))
	_box(pillar, Vector3(0, 4, 0), Vector3(1.1, 8, 0.7), CONCRETE, "concrete_wall")
	_tv(Vector3(-5, 2.6, 26.56), 180)


func _sofa(pos: Vector3, yaw: float, seats: int = 3) -> void:
	var couch := _prop("Couch" if seats > 1 else "Armchair", pos, yaw)
	var width := seats * 0.76 + 0.38
	_box(couch, Vector3(0, 0.19, 0), Vector3(width, 0.26, 1), LEATHER.darkened(0.25), "leather_worn")
	for side in [-1, 1]:
		var x: float = side * (width * 0.5 - 0.1)
		_box(couch, Vector3(x, 0.51, 0), Vector3(0.2, 0.42, 1), LEATHER, "leather_worn")
		_box(couch, Vector3(x, 0.72, 0.22), Vector3(0.17, 0.012, 0.36), WOOD, "leather_worn")
	for i in seats:
		var x := (i - (seats - 1) * 0.5) * 0.76
		var tint := LEATHER.lightened(0.015 * i)
		_box(couch, Vector3(x, 0.405, 0.11), Vector3(0.745, 0.2, 0.8), tint, "leather_worn")
		var back := _box(couch, Vector3(x, 0.66, -0.35), Vector3(0.75, 0.74, 0.24), LEATHER, "leather_worn")
		back.rotation_degrees.x = -6
		_box(couch, Vector3(x, 0.47, 0.512), Vector3(0.72, 0.009, 0.008), WOOD, "leather_worn")
	_solid(couch, Vector3(0, 0.35, 0), Vector3(width, 0.7, 1))
	_solid(couch, Vector3(0, 0.86, -0.35), Vector3(width, 0.32, 0.26))


func _table(pos: Vector3, size: Vector3, color: Color, surface: String) -> Node3D:
	var desk := _prop("Table", pos)
	_box(desk, Vector3(0, size.y - 0.04, 0), Vector3(size.x, 0.08, size.z), color, surface)
	for x in [-1, 1]:
		for z in [-1, 1]:
			_box(desk, Vector3(x * size.x * 0.4, size.y * 0.5, z * size.z * 0.4), Vector3(0.08, size.y, 0.08))
	_solid(desk, Vector3.UP * size.y * 0.5, size)
	return desk


func _ping_pong() -> void:
	var desk := _table(Vector3(14, 0, 20), Vector3(1.54, 0.76, 2.74), TABLE, "metal_painted")
	desk.name = "PingPong"
	for x in [-0.75, 0.0, 0.75]:
		_box(desk, Vector3(x, 0.762, 0), Vector3(0.016, 0.003, 2.72), PAPER)
	for side in [-1, 1]:
		_box(desk, Vector3(0, 0.762, side * 1.35), Vector3(1.5, 0.003, 0.02), PAPER)
		_box(desk, Vector3(side * 0.78, 0.84, 0), Vector3(0.035, 0.2, 0.035))
		var p := Vector3(side * 0.38, 0.78, side * 0.95)
		_round(desk, p, 0.102, 0.024, BLACK if side > 0 else WOOD, "rubber")
		var handle := _box(desk, p + Vector3(0.06, 0, side * 0.14), Vector3(0.045, 0.03, 0.14), WOOD, "wood_pallet")
		handle.rotation.y = side * 0.4
	_box(desk, Vector3(0, 0.84, 0), Vector3(1.56, 0.15, 0.012), Color(0.1, 0.1, 0.11, 0.68), "fabric_tech")
	_box(desk, Vector3(0, 0.92, 0), Vector3(1.6, 0.015, 0.02), PAPER, "fabric_tech")


func _lockers() -> void:
	for i in LOCKERS:
		var locker := _prop("Locker", Vector3(14.5 + i * 0.68, 0, 27.4), 180)
		_box(locker, Vector3(0, 1.1, 0), Vector3(0.67, 2.2, 0.72))
		var paint := OLIVE if i % 3 else CONCRETE
		_box(locker, Vector3(0, 1.13, 0.37), Vector3(0.62, 2.06, 0.04), paint, "metal_stained")
		_box(locker, Vector3(0.21, 1.1, 0.42), Vector3(0.055, 0.2, 0.07), BLACK)
		_box(locker, Vector3(0, 1.97, 0.395), Vector3(0.2, 0.07, 0.012), PAPER)
		for j in 3:
			_box(locker, Vector3(0, 1.66 + j * 0.06, 0.395), Vector3(0.35, 0.022, 0.015), BLACK)


func _vending() -> void:
	var machine := _prop("Vending", Vector3(-14, 0, 26.3), 180)
	_box(machine, Vector3(0, 1.12, 0), Vector3(1.35, 2.24, 0.94), CONCRETE, "metal_stained")
	_box(machine, Vector3(-0.14, 1.36, 0.48), Vector3(0.92, 1.46, 0.04), WARM, "glass_dirty", GLOW)
	for row in 4:
		var y := 0.76 + row * 0.33
		_box(machine, Vector3(-0.14, y, 0.54), Vector3(0.92, 0.04, 0.12))
		for i in 5:
			if (row + i) % 5 != 0:
				_round(machine, Vector3(-0.48 + i * 0.17, y + 0.13, 0.55), 0.06, 0.22, OLIVE if i % 2 else WOOD)
	_box(machine, Vector3(0.47, 1.35, 0.49), Vector3(0.22, 0.53, 0.07), BLACK)
	_box(machine, Vector3(0.47, 1.49, 0.53), Vector3(0.14, 0.04, 0.02), WARM)
	_box(machine, Vector3(-0.14, 0.37, 0.48), Vector3(0.83, 0.24, 0.06), BLACK)


func _tv(pos: Vector3, yaw: float) -> void:
	var tv := _prop("TV", pos, yaw)
	_box(tv, Vector3.ZERO, Vector3(2.56, 1.51, 0.18), BLACK, "plastic_dark")
	var screen := QuadMesh.new()
	screen.size = Vector2(2.4, 1.35)
	_mesh(tv, Vector3(0, 0, 0.095), screen, Color.WHITE, "tv_static", TV_GLOW)


func _red_panel() -> void:
	var panel := _prop("WestPanel", Vector3(-27.5, 0, 17), 90)
	# Closely spaced paint bands darken toward the dirty kick plate.
	for i in 32:
		var dirt := 0.55 * pow(1.0 - i / 31.0, 3.0)
		_box(panel, Vector3(0, (i + 0.5) * 0.125, 0), Vector3(10, 0.125, 0.16), RED.darkened(dirt))
	for i in 42:
		var p := Vector3(_rng.randf_range(-4.6, 4.6), _rng.randf_range(0.1, 1.5), 0.081)
		_box(panel, p, Vector3(_rng.randf_range(0.04, 0.6), 0.018, 0.005), STEEL, "metal_stained")
	_solid(panel, Vector3(0, 2, 0), Vector3(10, 4, 0.16))


func _clerestory() -> void:
	for x in [-15.0, -6.3, 14.0]:
		var pos := Vector3(x, SHAFT_HEIGHT, 16 if x == -15 else 21.5)
		var gap := _prop("Skylight", pos)
		for side in [-1, 1]:
			_box(gap, Vector3(1.6 * side, 0, 0), Vector3(2.5, 0.2, 4), CONCRETE, "concrete_wall")
		_box(gap, Vector3.ZERO, Vector3(0.7, 0.05, 4), DAY, "glass_dirty", GLOW)
		var spot := SpotLight3D.new()
		spot.rotation_degrees.x = -90
		spot.light_color = DAY
		spot.light_energy = DAY_ENERGY
		spot.light_volumetric_fog_energy = FOG_ENERGY
		spot.spot_range = SHAFT_HEIGHT * 1.5
		spot.spot_angle = SHAFT_ANGLE
		spot.shadow_enabled = false
		gap.add_child(spot)
		_lights += 1
		var cone := CylinderMesh.new()
		cone.height = SHAFT_HEIGHT
		cone.top_radius = 0.3
		cone.bottom_radius = SHAFT_HEIGHT * tan(deg_to_rad(SHAFT_ANGLE))
		cone.cap_bottom = false
		cone.cap_top = false
		_mesh(gap, Vector3.DOWN * SHAFT_HEIGHT * 0.5, cone, Color(DAY, SHAFT_ALPHA), "dust", GLOW)
	for x in [-11.0, 11.0]:
		var strip := _prop("Strip", Vector3(x, 6.8, 9))
		_box(strip, Vector3.ZERO, Vector3(5, 0.18, 0.52))
		_box(strip, Vector3(0, -0.1, 0), Vector3(4.8, 0.05, 0.35), WARM, "glass_dirty", GLOW)
		_omni(strip.position + Vector3.DOWN * 0.4, WARM, STRIP_ENERGY, STRIP_RANGE)
		for side in [-1, 1]:
			_box(strip, Vector3(side * 2.25, 0.6, 0), Vector3(0.045, 1.2, 0.045))
		for strand in 3:
			var a := Vector3(-2.25, 1.2, 0.35 + strand * 0.07)
			for i in range(1, 9):
				var t := i / 8.0
				var b := Vector3(-2.25 + 4.5 * t, 1.2 - (1.7 + strand * 0.21) * 4 * t * (1 - t), a.z)
				_rod(strip, a, b, 0.033, BLACK, "rubber")
				a = b


func _wall(pos: Vector3, size: Vector3) -> void:
	_box(self, pos, size, CONCRETE, "concrete_wall")
	_solid(self, pos, size)


func _lounge() -> void:
	for z in [4.1, 21.9]:
		_wall(Vector3(-49, 2.5, z), Vector3(18, 5, 0.2))
		_box(self, Vector3(-49, 0.35, z + signf(13 - z) * 0.11), Vector3(17.6, 0.7, 0.04), OLIVE)
	_wall(Vector3(-57.9, 2.5, 13), Vector3(0.2, 5, 17.6))
	_wall(Vector3(-40.1, 2.5, 7.6), Vector3(0.2, 5, 6.8))
	_wall(Vector3(-40.1, 2.5, 17.9), Vector3(0.2, 5, 7.8))
	_wall(Vector3(-40.1, 4.1, 12.5), Vector3(0.2, 1.8, 3))
	_box(self, Vector3(-49, 5.1, 13), Vector3(18, 0.2, 18), CONCRETE, "concrete_wall")
	_box(self, Vector3(-40.1, 3.23, 12.5), Vector3(0.26, 0.06, 3), WARM, "glass_dirty", GLOW)
	_sofa(Vector3(-51, 0, 11), 0)
	_sofa(Vector3(-53.3, 0, 13.25), 110, 1)
	_sofa(Vector3(-48.7, 0, 13.25), -110, 1)
	var table := _table(Vector3(-51, 0, 12.95), Vector3(2.35, 0.49, 1.15), WOOD, "wood_pallet")
	_mug(table, Vector3(-0.75, 0.49, 0.2), PAPER)
	_mug(table, Vector3(0.44, 0.49, -0.27), OLIVE)
	_tv(Vector3(-51, 2.15, 21.71), 180)
	_coffee()
	_bookshelf()
	_lamps()
	_plant()
	_poster(Vector3(-54, 2.3, 4.22), 0, OLIVE)
	_poster(Vector3(-44, 2.3, 21.78), 180, WOOD)
	_poster(Vector3(-57.78, 2.3, 10), 90, TABLE)


func _mug(parent: Node3D, pos: Vector3, tint: Color) -> void:
	_round(parent, pos + Vector3.UP * 0.075, 0.067, 0.15, tint, "ceramic")
	_round(parent, pos + Vector3.UP * 0.15, 0.056, 0.003, BLACK, "coffee")
	var handle := TorusMesh.new()
	handle.inner_radius = 0.032
	handle.outer_radius = 0.047
	handle.rings = 12
	handle.ring_segments = 6
	_mesh(parent, pos + Vector3(0.075, 0.08, 0), handle, tint, "ceramic").rotation.x = PI * 0.5


func _coffee() -> void:
	var counter := _prop("CoffeeCounter", Vector3(-46, 0, 4.85))
	_box(counter, Vector3(0, 0.46, 0), Vector3(4.7, 0.92, 1), OLIVE)
	_box(counter, Vector3(0, 0.96, 0), Vector3(4.9, 0.08, 1.15), WOOD, "wood_pallet")
	for x in [-1.7, -0.55, 0.55, 1.7]:
		_box(counter, Vector3(x, 0.49, 0.51), Vector3(1.08, 0.79, 0.03), CONCRETE)
		_box(counter, Vector3(x, 0.77, 0.55), Vector3(0.37, 0.045, 0.06))
	_box(counter, Vector3(0, 1.41, -0.16), Vector3(1, 0.82, 0.56), BLACK, "plastic_dark")
	_box(counter, Vector3(0, 1.69, 0.24), Vector3(1.03, 0.27, 0.49), STEEL, "metal_stained")
	_box(counter, Vector3(0, 1.04, 0.29), Vector3(1, 0.08, 0.41))
	_round(counter, Vector3(0, 1.94, -0.11), 0.21, 0.24, WOOD, "glass_dirty")
	_round(counter, Vector3(0, 2.07, -0.11), 0.23, 0.04, BLACK)
	for side in [-1, 1]:
		_round(counter, Vector3(side * 0.21, 1.48, 0.31), 0.055, 0.16, BLACK)
		_box(counter, Vector3(side * 0.21, 1.71, 0.49), Vector3(0.09, 0.055, 0.02), WARM, "plastic_dark", GLOW)
	_mug(counter, Vector3(-0.21, 1.08, 0.31), PAPER)
	_mug(counter, Vector3(0.88, 1, 0.14), OLIVE)
	_mug(counter, Vector3(1.23, 1, -0.05), PAPER)


func _bookshelf() -> void:
	var shelf := _prop("Bookshelf", Vector3(-57.48, 0, 16), 90)
	for side in [-1, 1]:
		_box(shelf, Vector3(side * 1.5, 1.29, 0), Vector3(0.09, 2.58, 0.55), WOOD, "wood_pallet")
	var spines := [OLIVE, TABLE, WOOD, CONCRETE, LEATHER, PAPER]
	for row in 6:
		var y := row * 0.5 + 0.04
		_box(shelf, Vector3(0, y, 0), Vector3(3, 0.08, 0.54), WOOD, "wood_pallet")
		if row == 5:
			break
		for i in 18:
			if (i + row * 3) % 13 < 2:
				continue
			var height := _rng.randf_range(0.27, 0.41)
			var p := Vector3(-1.36 + i * 0.16, y + 0.04 + height * 0.5, 0.035)
			_box(shelf, p, Vector3(0.145, height, 0.37), spines[_rng.randi_range(0, 5)], "paper")


func _lamps() -> void:
	var lamp := _prop("FloorLamp", Vector3(-53.1, 0, 10.6))
	_round(lamp, Vector3.UP * 0.045, 0.33, 0.09, STEEL)
	_round(lamp, Vector3.UP * 0.82, 0.035, 1.64, STEEL)
	var shade := CylinderMesh.new()
	shade.top_radius = 0.24
	shade.bottom_radius = 0.44
	shade.height = 0.48
	_mesh(lamp, Vector3.UP * 1.66, shade, WARM, "fabric_tech", GLOW)
	_omni(lamp.position + Vector3.UP * 1.45, AMBER, LAMP_ENERGY, LAMP_RANGE)
	var blue := _prop("BlueLamp", Vector3(-48.6, 1.8, 21.64))
	_box(blue, Vector3.ZERO, Vector3(0.46, 0.68, 0.32))
	_box(blue, Vector3(0, 0, -0.18), Vector3(0.33, 0.53, 0.12), BLUE, "glass_dirty", GLOW)
	_omni(blue.position + Vector3.FORWARD * 0.4, BLUE, BLUE_ENERGY, BLUE_RANGE)


func _plant() -> void:
	var pot := _prop("DryPlant", Vector3(-55.8, 0, 20.3))
	_round(pot, Vector3.UP * 0.34, 0.42, 0.68, OLIVE)
	_round(pot, Vector3.UP * 0.68, 0.37, 0.02, BLACK)
	for i in 9:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 9)
		var tip := Vector3.UP * _rng.randf_range(1.44, 2.15) + dir * 0.43
		_rod(pot, Vector3.UP * 0.67, tip, 0.018, WOOD, "wood_pallet")
		var leaf := _box(pot, tip + dir * 0.17 - Vector3.UP * 0.17, Vector3(0.5, 0.02, 0.12), Color(0.32, 0.29, 0.24), "dry_leaf")
		leaf.rotation = Vector3(0, i * TAU / 9, -PI * 0.25)


func _poster(pos: Vector3, yaw: float, ink: Color) -> void:
	var poster := _prop("Poster", pos, yaw)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(1.5, 2.1)
	_mesh(poster, Vector3.ZERO, sheet, PAPER, "paper")
	for i in 3:
		var stripe := _box(poster, Vector3((i - 1) * 0.31, 0.2, 0.005), Vector3(0.25, 1.18, 0.005), ink, "paper")
		stripe.rotation.z = -0.32
		_box(poster, Vector3(-0.1 * i, -0.58 - i * 0.12, 0.005), Vector3(1.19 - i * 0.2, 0.055, 0.005), STEEL, "paper")


static func self_test() -> bool:
	var root := Node3D.new()
	var room = new()
	root.add_child(room)
	room._ready()
	var before: PackedByteArray = room._noise.get_data()
	room._process(TV_INTERVAL)
	var ok: bool = room._noise.get_data() != before and room._props > 0
	var aisle := AABB(Vector3(-3, 0, 0), Vector3(6, 5, 28))
	var doorway := AABB(Vector3(-41.4, 0, 11), Vector3(2.8, 3, 3))
	var spots := 0
	var blues := 0
	var lights := 0
	for child in room.find_children("*", "", true, false):
		if child is MeshInstance3D:
			ok = ok and child.has_meta("surface")
		if child is Light3D:
			lights += 1
			if child is SpotLight3D:
				spots += 1
			if child.light_color == BLUE:
				blues += 1
		if child is StaticBody3D:
			var col := child.get_child(0) as CollisionShape3D
			var shape := col.shape as BoxShape3D
			var bounds := AABB(-shape.size * 0.5, shape.size)
			var node := col as Node3D
			while node != room:
				bounds = node.transform * bounds
				node = node.get_parent() as Node3D
			ok = ok and not bounds.intersects(aisle) and not bounds.intersects(doorway)
	root.free()
	return ok and spots == 3 and blues == 1 and lights <= LIGHT_LIMIT
