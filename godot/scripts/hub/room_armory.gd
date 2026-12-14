extends Node3D

const HunyuanHero = preload("res://scripts/hub/hunyuan_hero.gd")
## East hub armory. All displays are static scenery except the turntable.

const TURN_RATE := 0.3
const SPOT_ENERGY := 3.0
const SPOT_RANGE := 6.0
const SPOT_ANGLE := 24.0
const BENCH_ENERGY := 1.8
const BENCH_RANGE := 8.0
const ENTRY_ENERGY := 0.8
const ENTRY_RANGE := 4.0
const AMBER := Color(0.85, 0.78, 0.63)
# Dull amber, never red: red and blue are reserved for team light (i08 2.2, armory door end).
const WARN := Color(0.72, 0.52, 0.24)
const INK := Color(0.68, 0.67, 0.61)
const STEEL := Color(0.16, 0.16, 0.17)
const DARK := Color(0.12, 0.12, 0.13)
const BAR_SPACING := 0.145
const RACK_ROWS := 4
const HERO := Vector3(50.4, 0, 14.45)
const WEST := -90.0

var _materials: Dictionary[String, StandardMaterial3D] = {}
var _boxes: Dictionary[Vector3, BoxMesh] = {}
var _drums: Dictionary[Vector2, CylinderMesh] = {}
var _turntable: Node3D
var _guns := 0
var _props := 0
var _lights := 0


var _hero_can := false


func _ready() -> void:
	_palette()
	_shell()
	_cage()
	_racks()
	_counter()
	_showpiece()
	_bench()
	_storage()
	_cart()
	_poster()
	_floor_marks()
	print("ROOM_ARMORY guns=%d props=%d lights=%d" % [_guns, _props, _lights])


func _process(delta: float) -> void:
	if is_instance_valid(_turntable):
		_turntable.rotate_y(TURN_RATE * delta)


func _finish(key: String, tint: Color, metal: float = 0.0, glow: bool = false) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.metallic = metal
	mat.roughness = 0.82 - metal * 0.55
	if glow:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = 2.0
	_materials[key] = mat


func _palette() -> void:
	_finish("concrete_wall", Color(0.37, 0.37, 0.36))
	_finish("gunmetal", DARK, 0.64)
	_finish("metal_stained", STEEL, 0.52)
	_finish("metal_painted", Color(0.30, 0.31, 0.27), 0.28)
	_finish("edge", Color(0.44, 0.44, 0.43), 0.72)
	_finish("rubber", Color(0.065, 0.065, 0.07))
	_finish("fabric_tech", Color(0.19, 0.19, 0.18))
	_finish("wood_pallet", Color(0.30, 0.23, 0.16))
	_finish("glass_dirty", Color(0.57, 0.57, 0.55, 0.16))
	_materials["glass_dirty"].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials["glass_dirty"].roughness = 0.22
	_finish("stencil", Color(0.49, 0.48, 0.43))
	_finish("lamp", AMBER, 0, true)
	_finish("entry", WARN, 0, true)


func _group(parent: Node3D, title: String, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var node := Node3D.new()
	node.name = title
	node.position = pos
	node.rotation_degrees.y = yaw
	parent.add_child(node, true)
	return node


func _prop(title: String, pos: Vector3, yaw: float = 0.0) -> Node3D:
	_props += 1
	return _group(self, title, pos, yaw)


func _mesh(parent: Node3D, mesh: Mesh, pos: Vector3, key: String, rot: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	part.rotation_degrees = rot
	part.material_override = _materials[key]
	part.set_meta("surface", key)
	if key == "glass_dirty":
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part


func _box(parent: Node3D, pos: Vector3, size: Vector3, key: String = "metal_stained", roll: float = 0.0) -> void:
	if not _boxes.has(size):
		var mesh := BoxMesh.new()
		mesh.size = size
		_boxes[size] = mesh
	_mesh(parent, _boxes[size], pos, key, Vector3(0, 0, roll))


func _cylinder(radius: float, height: float) -> CylinderMesh:
	var key := Vector2(radius, height)
	if not _drums.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = height
		mesh.radial_segments = 12 if radius < 0.1 else 32
		mesh.rings = 0
		_drums[key] = mesh
	return _drums[key]


func _drum(parent: Node3D, pos: Vector3, radius: float, height: float, key: String, rot: Vector3 = Vector3.ZERO) -> void:
	_mesh(parent, _cylinder(radius, height), pos, key, rot)


func _solid(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.position = pos
	body.add_child(col)
	add_child(body)


func _label(parent: Node3D, pos: Vector3, caption: String, scale_px: float, yaw: float = 0.0) -> void:
	var label := Label3D.new()
	label.text = caption
	label.pixel_size = scale_px
	label.modulate = INK
	label.outline_size = 0
	label.position = pos
	label.rotation_degrees.y = yaw
	parent.add_child(label)


func _omni(pos: Vector3, tint: Color, energy: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tint
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = false
	add_child(light)
	_lights += 1


func _wall(pos: Vector3, size: Vector3) -> void:
	_box(self, pos, size, "concrete_wall")
	_solid(pos, size)


func _shell() -> void:
	for z in [4.15, 21.85]:
		_wall(Vector3(49, 2.5, z), Vector3(18, 5, 0.3))
	_wall(Vector3(57.85, 2.5, 13), Vector3(0.3, 5, 17.4))
	_wall(Vector3(40.15, 2.5, 8.15), Vector3(0.3, 5, 7.7))
	_wall(Vector3(40.15, 2.5, 18.35), Vector3(0.3, 5, 6.7))
	_wall(Vector3(40.15, 4.1, 13.5), Vector3(0.3, 1.8, 3))
	# Slab strips leave two long slots with steel reveals.
	for z in [5.5, 20.5]:
		_box(self, Vector3(49, 4.87, z), Vector3(17.4, 0.26, 2.4), "concrete_wall")
	for x in [42.15, 55.85]:
		_box(self, Vector3(x, 4.87, 13), Vector3(3.7, 0.26, 12.6), "concrete_wall")
	_box(self, Vector3(49, 4.87, 13), Vector3(6, 0.26, 12.6), "concrete_wall")
	for x in [44, 46, 52, 54]:
		_box(self, Vector3(x, 4.8, 13), Vector3(0.09, 0.4, 12.6))
	for z in [6.7, 10.9, 15.1, 19.3]:
		_box(self, Vector3(49, 4.63, z), Vector3(17.4, 0.22, 0.13))
	for z in [11.9, 15.1]:
		_box(self, Vector3(40.15, 1.6, z), Vector3(0.48, 3.2, 0.2))
	_box(self, Vector3(39.95, 4.17, 13.5), Vector3(0.12, 0.85, 3.4))
	_label(self, Vector3(39.88, 4.17, 13.5), "ARMORY", 0.017, WEST)
	_box(self, Vector3(39.97, 3.46, 13.5), Vector3(0.26, 0.29, 0.9))
	_box(self, Vector3(39.81, 3.46, 13.5), Vector3(0.1, 0.16, 0.75), "entry")
	_omni(Vector3(39.53, 3.4, 13.5), WARN, ENTRY_ENERGY, ENTRY_RANGE)


func _panel(start: Vector3, length: float, along_z: bool) -> void:
	var panel := _group(self, "CagePanel", start, WEST if along_z else 0.0)
	var bars := MultiMesh.new()
	bars.transform_format = MultiMesh.TRANSFORM_3D
	bars.mesh = _cylinder(0.015, 3.5)
	bars.instance_count = ceili(length / BAR_SPACING)
	for i in bars.instance_count:
		var x := length * (i + 0.5) / bars.instance_count
		bars.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, 1.75, 0)))
	var grille := MultiMeshInstance3D.new()
	grille.multimesh = bars
	grille.material_override = _materials["gunmetal"]
	grille.set_meta("surface", "gunmetal")
	panel.add_child(grille)
	for y in [0.08, 0.85, 1.7, 2.55, 3.48]:
		_box(panel, Vector3(length * 0.5, y, 0), Vector3(length, 0.055, 0.055), "gunmetal")
	for x in [0.0, length * 0.5, length]:
		_box(panel, Vector3(x, 1.75, 0), Vector3(0.09, 3.5, 0.09), "gunmetal")
	var span := (Vector3.BACK if along_z else Vector3.RIGHT) * length
	_solid(start + span * 0.5 + Vector3.UP * 1.75, span + Vector3(0.09, 3.5, 0.09))


func _cage() -> void:
	for z in [6, 20]:
		_panel(Vector3(48, 0, z), 9, false)
	_panel(Vector3(57, 0, 6), 14, true)
	_panel(Vector3(48, 0, 6), 5.95, true)
	_panel(Vector3(48, 0, 15.05), 4.95, true)
	_box(self, Vector3(48, 3.41, 13.5), Vector3(0.16, 0.18, 3.2))
	# Sliding gate parked against the inside of the cage.
	_panel(Vector3(48.18, 0, 15.05), 3.1, true)
	_box(self, Vector3(48.12, 1.35, 15.23), Vector3(0.1, 0.42, 0.08), "edge")
	_box(self, Vector3(47.91, 3.13, 13.5), Vector3(0.08, 0.45, 2.15))
	_label(self, Vector3(47.86, 3.13, 13.5), "ISSUE  /  02", 0.009, WEST)


func _model(title: String) -> Node3D:
	_guns += 1
	var model := Node3D.new()
	model.name = title
	return model


func _mount(parent: Node3D, model: Node3D, pos: Vector3, pitch: float = 0.0) -> void:
	model.position = pos
	model.rotation_degrees.x = pitch
	parent.add_child(model, true)


func _build_carbine() -> Node3D:
	var m := _model("Carbine")
	_box(m, Vector3.ZERO, Vector3(0.34, 0.115, 0.085), "gunmetal")
	_box(m, Vector3(-0.3, 0.016, 0), Vector3(0.3, 0.065, 0.064))
	_box(m, Vector3(-0.41, -0.025, 0), Vector3(0.16, 0.14, 0.08), "gunmetal", 8)
	_box(m, Vector3(-0.495, -0.03, 0), Vector3(0.025, 0.17, 0.085), "rubber", 8)
	_box(m, Vector3(-0.105, -0.118, 0), Vector3(0.064, 0.16, 0.06), "rubber", -18)
	_box(m, Vector3(0.084, -0.13, 0), Vector3(0.085, 0.19, 0.055), "metal_stained", 12)
	_box(m, Vector3(0.105, -0.222, 0), Vector3(0.09, 0.02, 0.06), "gunmetal", 12)
	_drum(m, Vector3(0.36, 0.014, 0), 0.022, 0.44, "gunmetal", Vector3(0, 0, 90))
	_drum(m, Vector3(0.56, 0.014, 0), 0.029, 0.075, "metal_stained", Vector3(0, 0, 90))
	_box(m, Vector3(0.31, 0.01, 0), Vector3(0.29, 0.09, 0.078))
	for i in 7:
		_box(m, Vector3(0.195 + i * 0.038, 0.015, 0), Vector3(0.02, 0.03, 0.08), "rubber")
	_box(m, Vector3(0.14, 0.06, 0), Vector3(0.59, 0.009, 0.072), "edge")
	_box(m, Vector3(-0.04, 0.083, 0), Vector3(0.09, 0.04, 0.05), "gunmetal")
	_drum(m, Vector3(-0.04, 0.115, 0), 0.043, 0.13, "metal_stained", Vector3(0, 0, 90))
	_box(m, Vector3(0.42, 0.085, 0), Vector3(0.021, 0.05, 0.024), "gunmetal")
	return m


func _build_pistol() -> Node3D:
	var m := _model("Pistol")
	_box(m, Vector3.ZERO, Vector3(0.26, 0.052, 0.043), "gunmetal")
	_box(m, Vector3(0, 0.022, 0), Vector3(0.245, 0.005, 0.045), "edge")
	_box(m, Vector3(-0.012, -0.038, 0), Vector3(0.18, 0.028, 0.039))
	_box(m, Vector3(-0.091, -0.097, 0), Vector3(0.062, 0.14, 0.043), "rubber", -16)
	_box(m, Vector3(-0.108, -0.161, 0), Vector3(0.069, 0.016, 0.048), "gunmetal", -16)
	_box(m, Vector3(-0.02, -0.086, 0), Vector3(0.08, 0.009, 0.02))
	_box(m, Vector3(0.018, -0.067, 0), Vector3(0.009, 0.042, 0.02))
	for x in [-0.108, 0.109]:
		_box(m, Vector3(x, 0.032, 0), Vector3(0.018, 0.013, 0.019), "gunmetal")
	for i in 5:
		_box(m, Vector3(-0.116 + i * 0.009, 0, 0), Vector3(0.004, 0.032, 0.045), "metal_stained", -15)
	return m


func _build_smg() -> Node3D:
	var m := _model("SMG")
	_box(m, Vector3.ZERO, Vector3(0.34, 0.103, 0.078), "gunmetal")
	_box(m, Vector3(0.0, 0.05, 0), Vector3(0.33, 0.008, 0.07), "edge")
	_box(m, Vector3(-0.08, -0.105, 0), Vector3(0.058, 0.14, 0.05), "rubber", -10)
	_box(m, Vector3(0.065, -0.142, 0), Vector3(0.052, 0.21, 0.04), "metal_stained", 5)
	_box(m, Vector3(0.074, -0.24, 0), Vector3(0.058, 0.018, 0.045), "rubber", 5)
	for y in [-0.03, 0.03]:
		_box(m, Vector3(-0.25, y, 0), Vector3(0.17, 0.013, 0.03))
	_box(m, Vector3(-0.34, -0.02, 0), Vector3(0.023, 0.132, 0.054), "rubber")
	_drum(m, Vector3(0.23, 0, 0), 0.024, 0.17, "gunmetal", Vector3(0, 0, 90))
	for i in 5:
		_drum(m, Vector3(0.176 + i * 0.021, 0, 0), 0.044, 0.016, "metal_stained", Vector3(0, 0, 90))
	for x in [-0.135, 0.14]:
		_box(m, Vector3(x, 0.069, 0), Vector3(0.026, 0.034, 0.03), "gunmetal")
	return m


func _build_knife() -> Node3D:
	var m := _model("Knife")
	_drum(m, Vector3(-0.115, 0, 0), 0.023, 0.15, "rubber", Vector3(0, 0, 90))
	_box(m, Vector3(-0.04, 0, 0), Vector3(0.015, 0.098, 0.032), "gunmetal")
	_box(m, Vector3(0.045, 0, 0), Vector3(0.16, 0.048, 0.012), "edge")
	_box(m, Vector3(0.045, 0.009, 0), Vector3(0.16, 0.029, 0.014))
	for i in 10:
		_box(m, Vector3(0.129 + 0.008 * i, 0, 0), Vector3(0.008, 0.046 - i * 0.0045, 0.012), "edge")
	return m


func _racks() -> void:
	for z in [9.0, 17.55]:
		var rack := _prop("LongRack", Vector3(47.87, 0, z), WEST)
		_box(rack, Vector3(0, 1.59, 0), Vector3(1.86, 2.52, 0.12), "metal_painted")
		_solid(Vector3(47.77, 1.59, z), Vector3(0.4, 2.85, 1.86))
		for x in [-0.83, 0.83]:
			_box(rack, Vector3(x, 1.59, 0.085), Vector3(0.06, 2.52, 0.06))
		for i in RACK_ROWS:
			var y := 0.77 + i * 0.56
			_box(rack, Vector3(0, y - 0.056, 0.073), Vector3(1.6, 0.05, 0.02))
			for x in [-0.42, 0.33]:
				_box(rack, Vector3(x, y - 0.056, 0.16), Vector3(0.04, 0.03, 0.2), "edge")
			_mount(rack, _build_carbine(), Vector3(0, y, 0.17))
	var board := _prop("Pegboard", Vector3(56.86, 1.6, 13.5), WEST)
	_box(board, Vector3.ZERO, Vector3(3.8, 2.4, 0.12), "metal_painted")
	_solid(Vector3(56.77, 1.6, 13.5), Vector3(0.38, 2.4, 3.8))
	for i in 19:
		_box(board, Vector3(-1.8 + i * 0.2, 0, 0.063), Vector3(0.02, 2.3, 0.009))
	for x in [-1.2, 0.0, 1.2]:
		for y in [-0.66, 0.0, 0.66]:
			var small: bool = y == 0
			var spread := 0.066 if small else 0.135
			for dx in [-spread, spread]:
				_drum(board, Vector3(x + dx, y, 0.16), 0.012, 0.2, "edge", Vector3(90, 0, 0))
			var model := _build_pistol() if small else _build_smg()
			_mount(board, model, Vector3(x, y + 0.06, 0.17))


func _counter() -> void:
	var c := _prop("IssueCounter", Vector3(52, 0, 12), WEST)
	_solid(Vector3(52, 0.57, 12), Vector3(1.12, 1.14, 3.2))
	_box(c, Vector3(0, 0.44, 0), Vector3(3.2, 0.88, 1.12))
	_box(c, Vector3(0, 0.895, 0), Vector3(3.15, 0.03, 1.07), "fabric_tech")
	for x in [-1.56, 1.56]:
		_box(c, Vector3(x, 1, 0), Vector3(0.07, 0.24, 1.12), "edge")
	for z in [-0.54, 0.54]:
		_box(c, Vector3(0, 1, z), Vector3(3.05, 0.24, 0.025), "glass_dirty")
		_box(c, Vector3(0, 1.12, z), Vector3(3.2, 0.035, 0.04), "edge")
	_box(c, Vector3(0, 1.12, 0), Vector3(3.12, 0.025, 1.06), "glass_dirty")
	var pistol := _build_pistol()
	var smg := _build_smg()
	var knife := _build_knife()
	_mount(c, pistol, Vector3(-1, 0.934, -0.05), -90)
	_mount(c, smg, Vector3(0, 0.955, -0.1), -90)
	_mount(c, knife, Vector3(1, 0.934, 0), -90)
	HunyuanHero.swap(pistol, "pistol", 0.100, Vector3.ZERO)
	HunyuanHero.swap(smg, "smg_hunyuan", 0.330, Vector3.ZERO)
	HunyuanHero.swap(knife, "knife", 0.150, Vector3.ZERO, "gunmetal", Color(0.24, 0.24, 0.25))
	_label(c, Vector3(0, 0.55, 0.565), "02   /   ISSUE", 0.006)


func _showpiece() -> void:
	var base := _prop("Plinth", HERO)
	_drum(base, Vector3(0, 0.08, 0), 0.7, 0.16, "gunmetal")
	_drum(base, Vector3(0, 0.63, 0), 0.37, 0.94, "metal_stained")
	_turntable = _group(base, "Turntable", Vector3(0, 1.14, 0), WEST)
	_drum(_turntable, Vector3.ZERO, 0.65, 0.08, "edge")
	_drum(_turntable, Vector3(0, 0.05, 0), 0.63, 0.03, "rubber")
	for x in [-0.23, 0.32]:
		_drum(_turntable, Vector3(x, 0.22, 0), 0.016, 0.32, "edge")
	var hero_carbine := _build_carbine()
	_mount(_turntable, hero_carbine, Vector3(0, 0.4, 0))
	HunyuanHero.swap(hero_carbine, "carbine", 0.421, Vector3.ZERO)
	_drum(base, Vector3(0, 4.54, 0), 0.22, 0.4, "gunmetal")
	_drum(base, Vector3(0, 4.33, 0), 0.17, 0.02, "lamp")
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 4.27, 0)
	spot.rotation_degrees.x = -90
	spot.light_color = Color(1, 0.93, 0.82)
	spot.light_energy = SPOT_ENERGY
	spot.spot_range = SPOT_RANGE
	spot.spot_angle = SPOT_ANGLE
	spot.shadow_enabled = true
	base.add_child(spot)
	_lights += 1


func _bench() -> void:
	var b := _prop("Workbench", Vector3(51, 0, 6.75))
	_box(b, Vector3(0, 0.95, 0), Vector3(4.4, 0.12, 1.16), "wood_pallet")
	for x in [-2, 2]:
		for z in [-0.47, 0.47]:
			_box(b, Vector3(x, 0.45, z), Vector3(0.11, 0.9, 0.11))
	_box(b, Vector3(0, 0.2, 0), Vector3(4, 0.08, 0.95))
	_drum(b, Vector3(-1.55, 1.07, 0.3), 0.2, 0.12, "gunmetal")
	_box(b, Vector3(-1.55, 1.17, 0.3), Vector3(0.24, 0.11, 0.55))
	for z in [0.19, 0.46]:
		_box(b, Vector3(-1.55, 1.26, z), Vector3(0.32, 0.18, 0.1), "edge")
	_drum(b, Vector3(-1.55, 1.16, 0.61), 0.038, 0.2, "edge", Vector3(90, 0, 0))
	_drum(b, Vector3(-1.55, 1.16, 0.67), 0.013, 0.3, "edge")
	_box(b, Vector3(0, 1.02, 0), Vector3(1.8, 0.02, 0.85), "rubber")
	for i in 4:
		var x := -0.64 + i * 0.24
		_drum(b, Vector3(x, 1.05, -0.04), 0.014, 0.37, "edge", Vector3(90, 0, 0))
		_drum(b, Vector3(x, 1.06, 0.23), 0.03, 0.2, "metal_painted", Vector3(90, 0, 0))
	_box(b, Vector3(1.4, 1.07, 0), Vector3(0.85, 0.12, 0.55), "metal_painted")
	_box(b, Vector3(1.4, 1.32, -0.27), Vector3(0.85, 0.52, 0.04), "metal_painted")
	_label(b, Vector3(1.4, 1.39, -0.245), "CLEANING KIT", 0.0026)
	for i in 4:
		_drum(b, Vector3(1.15 + i * 0.16, 1.23, 0), 0.057, 0.2, "edge")
		_drum(b, Vector3(1.15 + i * 0.16, 1.35, 0), 0.036, 0.04, "rubber")
	_drum(b, Vector3(0, 3.8, 0), 0.018, 1.92, "rubber")
	_drum(b, Vector3(0, 2.83, 0), 0.32, 0.12, "gunmetal")
	_drum(b, Vector3(0, 2.6, 0), 0.14, 0.34, "lamp")
	_drum(b, Vector3(0, 2.41, 0), 0.22, 0.035, "metal_stained")
	for i in 8:
		var p := Vector3(0.2, 2.6, 0).rotated(Vector3.UP, i * TAU / 8)
		_drum(b, p, 0.012, 0.38, "gunmetal")
	_omni(Vector3(51, 2.4, 7), AMBER, BENCH_ENERGY, BENCH_RANGE)


func _storage() -> void:
	for pos in [Vector3(43, 0, 6), Vector3(54.7, 0, 18.4), Vector3(44, 0, 19.5)]:
		var pallet := _prop("Pallet", pos)
		for x in [-0.8, 0.0, 0.8]:
			_box(pallet, Vector3(x, 0.07, 0), Vector3(0.15, 0.14, 1.5), "wood_pallet")
		for i in 7:
			_box(pallet, Vector3(0, 0.17, -0.63 + i * 0.21), Vector3(2, 0.06, 0.17), "wood_pallet")
		for x in [-0.47, 0.47]:
			var crate := _prop("Crate", pos + Vector3(x, 0.65, 0))
			_box(crate, Vector3.ZERO, Vector3(0.91, 0.9, 1.32), "wood_pallet")
			for dx in [-0.32, 0.32]:
				_box(crate, Vector3(dx, 0, 0), Vector3(0.06, 0.92, 1.34))
			_solid(crate.position, Vector3(0.93, 0.92, 1.34))
		for i in 5:
			_can(pos + Vector3((i % 3 - 1) * 0.55, 1.11 + (0.34 if i >= 3 else 0.0), 0.3), i % 2 == 0)


func _can(pos: Vector3, large: bool) -> void:
	var can := _prop("AmmoCan", pos)
	_box(can, Vector3(0, 0.145, 0), Vector3(0.49, 0.29, 0.29), "metal_painted")
	_box(can, Vector3(0, 0.31, 0), Vector3(0.51, 0.04, 0.31), "gunmetal")
	_box(can, Vector3(0, 0.335, 0), Vector3(0.2, 0.01, 0.04), "edge")
	_box(can, Vector3(-0.19, 0.24, 0.15), Vector3(0.045, 0.15, 0.02))
	_label(can, Vector3(0.02, 0.14, 0.148), "5.56" if large else "9MM", 0.0036)
	if not _hero_can:
		_hero_can = HunyuanHero.swap(can, "prop_ammo_crate", 0.252, Vector3(0, 0.113, 0), "metal_painted", Color(0.27, 0.29, 0.24))


func _cart() -> void:
	var cart := _prop("RollingCart", Vector3(46, 0, 6.8), 18)
	for y in [0.22, 0.92]:
		_box(cart, Vector3(0, y, 0), Vector3(1.4, 0.08, 0.7), "metal_painted")
	for x in [-0.62, 0.62]:
		for z in [-0.28, 0.28]:
			_drum(cart, Vector3(x, 0.1, z), 0.1, 0.065, "rubber", Vector3(90, 0, 0))
			_drum(cart, Vector3(x, 0.57, z), 0.025, 0.86, "edge")
	_drum(cart, Vector3(0.62, 1, 0), 0.03, 0.62, "rubber", Vector3(90, 0, 0))


func _poster() -> void:
	var board := _prop("Inventory", Vector3(45, 2, 21.6), 180)
	_box(board, Vector3.ZERO, Vector3(3.3, 2.65, 0.12))
	_label(board, Vector3(0, 1.09, 0.075), "ARMORY   /   INVENTORY", 0.006)
	var img := Image.create(512, 320, false, Image.FORMAT_RGBA8)
	img.fill(DARK)
	_outline(img, [35, 43, 144, 43, 144, 26, 191, 26, 191, 43, 375, 43, 375, 54, 474, 54, 474, 64, 375, 64, 375, 76, 243, 76, 251, 125, 217, 129, 206, 78, 171, 78, 157, 117, 134, 117, 145, 76, 90, 76, 35, 99])
	_outline(img, [35, 166, 102, 166, 102, 156, 254, 156, 254, 169, 310, 169, 310, 186, 254, 186, 254, 201, 214, 201, 218, 278, 196, 278, 189, 201, 151, 201, 138, 249, 113, 249, 120, 199, 48, 199, 48, 220, 35, 220])
	_outline(img, [349, 165, 473, 165, 473, 193, 399, 193, 383, 248, 353, 248, 368, 193, 349, 193])
	_outline(img, [344, 277, 388, 277, 388, 266, 395, 266, 395, 277, 477, 277, 449, 292, 395, 292, 395, 301, 388, 301, 388, 292, 344, 292])
	_finish("poster", Color.WHITE)
	_materials["poster"].uv1_triplanar = false
	_materials["poster"].albedo_texture = ImageTexture.create_from_image(img)
	var quad := QuadMesh.new()
	quad.size = Vector2(3.12, 1.95)
	_mesh(board, quad, Vector3(0, -0.16, 0.065), "poster", Vector3.ZERO)


func _outline(img: Image, coords: Array) -> void:
	var a := Vector2(coords[-2], coords[-1])
	for i in range(0, coords.size(), 2):
		var b := Vector2(coords[i], coords[i + 1])
		var steps := ceili(a.distance_to(b))
		for j in steps:
			var pixel := Vector2i(a.lerp(b, float(j) / steps))
			img.fill_rect(Rect2i(pixel, Vector2i(3, 3)), INK)
		a = b


func _floor_marks() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 412
	for z in [11.78, 15.22]:
		for i in 15:
			var x := 40.6 + i * 0.48
			_box(self, Vector3(x, 0.005, z), Vector3(rng.randf_range(0.32, 0.47), 0.008, 0.07), "stencil")
			_box(self, Vector3(x, 0.006, z + 0.05), Vector3(rng.randf_range(0.05, 0.36), 0.008, 0.012), "stencil")


static func self_test() -> bool:
	var root := Node3D.new()
	var room = new()
	root.add_child(room)
	room._ready()
	var ok: bool = room._guns == 21 and room._lights == 3 and room._props > 0
	var before: float = room._turntable.rotation.y
	room._process(1.0)
	ok = ok and is_equal_approx(room._turntable.rotation.y, before + TURN_RATE)
	var path := AABB(Vector3(38.8, 0, 12), Vector3(10.4, 3.1, 3))
	var shadows := 0
	for child in room.find_children("*", "", true, false):
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			ok = ok and child.has_meta("surface")
		if child is Light3D and child.shadow_enabled:
			shadows += 1
		if child is StaticBody3D:
			var col := child.get_child(0) as CollisionShape3D
			var shape := col.shape as BoxShape3D
			ok = ok and not AABB(child.position - shape.size * 0.5, shape.size).intersects(path)
	root.free()
	return ok and shadows == 1
