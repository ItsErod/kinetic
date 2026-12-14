extends Node3D

const HunyuanHero = preload("res://scripts/hub/hunyuan_hero.gd")
## West team locker room. The hub supplies the floor at y = 0.

const STEEL := Color(0.16, 0.16, 0.17)
const OLIVE := Color(0.30, 0.31, 0.27)
const AMBER := Color(1.0, 0.72, 0.35)
const WHITE := Color(0.85, 0.83, 0.76)
const RED := Color(0.69, 0.16, 0.16)
const BLUE := Color(0.18, 0.44, 0.82)
const STATION := Vector3(-44, 0, -41)
const TURN_RATE := 0.25
const FLICKER_RATE := 37.0
const SCREEN_MIN := 0.9
const SCREEN_MAX := 1.0
const HELMETS := 4
const LOCKER_WIDTH := 0.6
const AJAR_DEGREES := 15.0
const CALLSIGNS := [
	"KESTREL 03", "ODIN", "BRAVO 7", "MOTH", "ROOK 2", "HOUND",
	"PIKE 09", "SABLE", "WREN", "JACKAL", "CROW 5", "ECHO 12",
	"LYNX", "HATCH", "BISHOP", "FOX 4", "WARD", "RAVEN 8",
	"FLINT", "OSPREY", "DUST 6", "MACE", "SLATE", "TALON 01",
]
const SWATCHES := [
	OLIVE, Color(0.57, 0.51, 0.4), Color(0.4, 0.4, 0.4),
	Color(0.32, 0.24, 0.19), Color(0.2, 0.2, 0.21), Color(0.26, 0.24, 0.18),
]

var _materials: Dictionary[String, StandardMaterial3D] = {}
var _boxes: Dictionary[Vector3, BoxMesh] = {}
var _stand: Node3D
var _helmets: Array[Node3D] = []
var _variant := 0
var _team_color := RED
var _phase := 0.0
var _locker_count := 0
var _light_count := 0


func _ready() -> void:
	_build()
	print("ROOM_TEAM_LOCKER lockers=%d lights=%d" % [_locker_count, _light_count])


func _build() -> void:
	_palette()
	_shell()
	_locker_row(Vector3(-57.5, 0, -37), PI / 2, 0)
	_locker_row(Vector3(-55, 0, -49.5), 0, 12)
	_bench()
	_drying_rack()
	_floor_details()
	_platform()
	_terminal()
	_display_rack()
	_lighting()


func set_team(team: String) -> void:
	_team_color = BLUE if team.to_lower() == "blue" else RED
	if _materials.has("team_strip"):
		_materials["team_strip"].albedo_color = _team_color


func next_helmet() -> void:
	_variant = (_variant + 1) % HELMETS
	for i in _helmets.size():
		_helmets[i].visible = i == _variant


func _process(delta: float) -> void:
	if not is_instance_valid(_stand):
		return
	_stand.rotate_y(TURN_RATE * delta)
	_phase = fposmod(_phase + FLICKER_RATE * delta, TAU)
	var pulse := 0.5 + 0.35 * sin(_phase) + 0.15 * sin(3.0 * _phase)
	_materials["screen"].emission_energy_multiplier = lerpf(SCREEN_MIN, SCREEN_MAX, pulse)


func _finish(key: String, color: Color, rough: float = 0.75, metal: float = 0.0,
		glow: float = 0.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.uv1_triplanar = true
	mat.albedo_color = color
	mat.roughness = rough
	mat.metallic = metal
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	_materials[key] = mat


func _palette() -> void:
	_finish("concrete_wall", Color(0.36, 0.36, 0.35))
	_finish("gunmetal", STEEL, 0.48, 0.55)
	_finish("metal_painted", OLIVE, 0.52, 0.32)
	_finish("metal_stained", Color(0.4, 0.4, 0.38), 0.44, 0.65)
	_finish("mirror", Color(0.5, 0.5, 0.52), 0.3, 1.0)
	_finish("rubber", Color(0.06, 0.06, 0.055))
	_finish("leather_worn", Color(0.12, 0.105, 0.09))
	_finish("fabric_tech", Color(0.21, 0.22, 0.19))
	_finish("canvas", OLIVE)
	_finish("wood_pallet", Color(0.30, 0.23, 0.16))
	_finish("wet", Color(0.17, 0.17, 0.16), 0.18)
	_finish("team_strip", _team_color)
	_finish("screen", Color(0.14, 0.15, 0.15), 0.32, 0.0, SCREEN_MAX)
	_finish("fluorescent", WHITE, 0.5, 0.0, 2.0)
	_finish("lamp", Color(0.85, 0.78, 0.63), 0.5, 0.0, 1.6)


func _pivot(parent: Node3D, pos: Vector3, yaw: float = 0.0) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	node.rotation.y = yaw
	parent.add_child(node)
	return node


func _piece(parent: Node3D, pos: Vector3, mesh: Mesh, key: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.position = pos
	part.mesh = mesh
	part.material_override = _materials[key]
	part.set_meta("surface", key)
	parent.add_child(part)
	return part


func _box(parent: Node3D, pos: Vector3, size: Vector3, key: String) -> MeshInstance3D:
	if not _boxes.has(size):
		var mesh := BoxMesh.new()
		mesh.size = size
		_boxes[size] = mesh
	return _piece(parent, pos, _boxes[size], key)


func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float,
		key: String) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	return _piece(parent, pos, mesh, key)


func _sphere(parent: Node3D, pos: Vector3, radius: float, key: String,
		dome: bool = false) -> void:
	var mesh := SphereMesh.new()
	mesh.is_hemisphere = dome
	mesh.radius = radius
	mesh.height = radius if dome else radius * 2.0
	_piece(parent, pos, mesh, key)


func _quad(parent: Node3D, pos: Vector3, size: Vector2, key: String) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = size
	return _piece(parent, pos, mesh, key)


func _label(parent: Node3D, pos: Vector3, caption: String, pixel: float,
		lit: bool = false) -> void:
	var label := Label3D.new()
	label.text = caption
	label.position = pos
	label.pixel_size = pixel
	label.modulate = WHITE
	label.outline_size = 0
	label.shaded = not lit
	label.set_meta("surface", "lettering")
	parent.add_child(label)


func _solid(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.position = pos
	body.add_child(collision)
	parent.add_child(body)


func _wall(pos: Vector3, size: Vector3) -> void:
	_box(self, pos, size, "concrete_wall")
	_solid(self, pos, size)


func _shell() -> void:
	for z in [-49.9, -32.1]:
		_wall(Vector3(-49, 2.5, z), Vector3(18, 5, 0.2))
	_wall(Vector3(-57.9, 2.5, -41), Vector3(0.2, 5, 17.6))
	# East wall ends exactly at the two jambs, z = -42 and -39.
	_wall(Vector3(-40.1, 2.5, -45.9), Vector3(0.2, 5, 7.8))
	_wall(Vector3(-40.1, 2.5, -35.6), Vector3(0.2, 5, 6.8))
	_wall(Vector3(-40.1, 4.1, -40.5), Vector3(0.2, 1.8, 3))
	_box(self, Vector3(-49, 5.1, -41), Vector3(18, 0.2, 18), "concrete_wall")
	for z in [-42.09, -38.91]:
		_box(self, Vector3(-40.12, 1.6, z), Vector3(0.28, 3.2, 0.18), "gunmetal")
	for z in [-47, -41, -35]:
		_box(self, Vector3(-49, 4.87, z), Vector3(17.6, 0.26, 0.18), "gunmetal")
	for x in [-55, -51, -47, -43]:
		_box(self, Vector3(x, 2.49, -49.78), Vector3(0.035, 4.98, 0.03), "gunmetal")
		_box(self, Vector3(x, 2.49, -32.22), Vector3(0.035, 4.98, 0.03), "gunmetal")
	var mirror := _pivot(self, Vector3(-49, 1.36, -32.28), PI)
	_box(mirror, Vector3.ZERO, Vector3(3.2, 2.32, 0.12), "gunmetal")
	_quad(mirror, Vector3(0, 0, 0.065), Vector2(3.08, 2.2), "mirror")


func _locker_row(start: Vector3, yaw: float, first: int) -> void:
	var row := _pivot(self, start, yaw)
	for i in 12:
		var locker := _pivot(row, Vector3(i * LOCKER_WIDTH, 0, 0))
		_solid(locker, Vector3(0, 1, 0), Vector3(LOCKER_WIDTH, 2, 0.5))
		_box(locker, Vector3(0, 1, -0.025), Vector3(0.598, 2, 0.45), "gunmetal")
		_box(locker, Vector3(0, 1, 0.204), Vector3(0.56, 1.9, 0.01), "rubber")
		var angle := -deg_to_rad(AJAR_DEGREES) if i in [2, 9] else 0.0
		var hinge := _pivot(locker, Vector3(-0.286, 0, 0.23), angle)
		var door := _pivot(hinge, Vector3(0.286, 0, 0))
		_door(door, first + i)
		if first == 0 and i == 0:
			HunyuanHero.swap(locker, "prop_locker", 1.006, Vector3(0, 1.004, 0), "metal_painted", Color(0.24, 0.25, 0.26))
		_locker_count += 1
	_box(row, Vector3(3.3, 2.05, 0), Vector3(7.24, 0.1, 0.54), "metal_stained")
	_box(row, Vector3(3.3, 2.44, -0.21), Vector3(7.24, 0.44, 0.08), "gunmetal")
	_label(row, Vector3(3.3, 2.44, -0.16), "01   /   KIT" if first == 0 else "02   /   KIT", 0.009)


func _door(door: Node3D, index: int) -> void:
	# Two sloped faces meet at an inward crease of varying height and depth.
	var crease := 0.42 + (index % 5) * 0.13
	var depth := 0.008 + (index % 3) * 0.005
	var lower := _box(door, Vector3(0, crease - 0.1, -depth / 2),
			Vector3(0.57, 0.2, 0.036), "metal_painted")
	lower.rotation.x = -atan(depth / 0.2)
	var upper := _box(door, Vector3(0, crease + 0.1, -depth / 2),
			Vector3(0.57, 0.2, 0.036), "metal_painted")
	upper.rotation.x = atan(depth / 0.2)
	_box(door, Vector3(0, (crease - 0.14) / 2, 0), Vector3(0.57, crease - 0.26, 0.036), "metal_painted")
	_box(door, Vector3(0, (crease + 2.17) / 2, 0), Vector3(0.57, 1.77 - crease, 0.036), "metal_painted")
	for y in [0.13, 1.75]:
		for j in 3:
			_quad(door, Vector3(0, y + j * 0.048, 0.02), Vector2(0.32, 0.019), "rubber")
	_box(door, Vector3(0, 1.55, 0.024), Vector3(0.39, 0.115, 0.01), "gunmetal")
	_label(door, Vector3(0, 1.55, 0.032), CALLSIGNS[index], 0.0017)
	_box(door, Vector3(0.21, 1.21, 0.04), Vector3(0.046, 0.16, 0.05), "metal_stained")
	_box(door, Vector3(0.21, 1.16, 0.068), Vector3(0.01, 0.029, 0.008), "rubber")


func _bench() -> void:
	var bench := _pivot(self, Vector3(-50.5, 0, -41), PI / 2)
	_solid(bench, Vector3(0, 0.25, 0), Vector3(6, 0.5, 0.66))
	for z in [-0.225, 0.0, 0.225]:
		_box(bench, Vector3(0, 0.455, z), Vector3(6, 0.09, 0.21), "wood_pallet")
	for x in [-2.65, 0.0, 2.65]:
		_box(bench, Vector3(x, 0.38, 0), Vector3(0.09, 0.06, 0.65), "gunmetal")
		for z in [-0.24, 0.24]:
			_box(bench, Vector3(x, 0.18, z), Vector3(0.09, 0.36, 0.09), "gunmetal")
	for x in [-1.8, 0.9]:
		var kit := _pivot(bench, Vector3(x, 0, 0), x * 0.08)
		_box(kit, Vector3(0, 0.54, 0), Vector3(0.48, 0.08, 0.4), "fabric_tech")
		_box(kit, Vector3(0, 0.625, 0), Vector3(0.42, 0.09, 0.37), "canvas")
		_box(kit, Vector3(0, 0.68, -0.125), Vector3(0.17, 0.025, 0.09), "fabric_tech")
		for side in [-1, 1]:
			var boot := _pivot(kit, Vector3(side * 0.1, 0, 0.15), side * 0.16)
			_box(boot, Vector3(0, 0.023, 0), Vector3(0.15, 0.046, 0.34), "rubber")
			_box(boot, Vector3(0, 0.094, 0), Vector3(0.14, 0.1, 0.32), "leather_worn")
			_box(boot, Vector3(0, 0.2, -0.07), Vector3(0.14, 0.17, 0.17), "leather_worn")


func _drying_rack() -> void:
	var rack := _pivot(self, Vector3(-54.6, 0, -33.4), PI)
	for x in [-1.7, 1.7]:
		_box(rack, Vector3(x, 0.04, 0), Vector3(0.13, 0.08, 1), "gunmetal")
		_cylinder(rack, Vector3(x, 1, 0), 0.045, 2, "metal_stained")
	_cylinder(rack, Vector3(0, 2, 0), 0.04, 3.5, "metal_stained").rotation.z = PI / 2
	for i in 4:
		var coat := _pivot(rack, Vector3(-1.26 + i * 0.84, 0, 0), 0.33 * (i - 1))
		var cloth := "canvas" if i % 2 else "fabric_tech"
		_cylinder(coat, Vector3(0, 1.87, 0), 0.02, 0.3, "gunmetal")
		_box(coat, Vector3(0, 1.35, 0), Vector3(0.46, 0.85, 0.21), cloth)
		_box(coat, Vector3(0, 1.35, 0.11), Vector3(0.015, 0.84, 0.01), "gunmetal")
		for side in [-1, 1]:
			var sleeve := _cylinder(coat, Vector3(side * 0.28, 1.39, 0), 0.097, 0.73, cloth)
			sleeve.rotation.z = side * 0.19


func _floor_details() -> void:
	# Horizontal quads work as tread decals even on the compatibility renderer.
	for i in 10:
		var side := 1 if i % 2 else -1
		var step := _pivot(self, Vector3(-52.6 + side * 0.11, 0.006, -36 - i * 0.56), side * 0.12)
		for j in 6:
			if j == 3:
				continue
			var tread := _quad(step, Vector3(0, 0, j * 0.052 - 0.13), Vector2(0.117, 0.035), "wet")
			tread.rotation.x = -PI / 2
	var drain := _pivot(self, Vector3(-53, 0, -42))
	_box(drain, Vector3.ZERO, Vector3(0.65, 0.016, 0.65), "rubber")
	for i in 10:
		_box(drain, Vector3(i * 0.062 - 0.279, 0.01, 0), Vector3(0.03, 0.014, 0.62), "metal_stained")


func _platform() -> void:
	var stage := _pivot(self, STATION)
	_cylinder(stage, Vector3(0, 0.075, 0), 1.44, 0.15, "gunmetal")
	_cylinder(stage, Vector3(0, 0.154, 0), 1.34, 0.008, "metal_stained")
	_cylinder(stage, Vector3(0, 0.16, 0), 1.29, 0.008, "rubber")
	_stand = _pivot(stage, Vector3(0, 0.164, 0), PI / 2)
	_stand.name = "ArmorStand"
	_cylinder(_stand, Vector3(0, 0.055, 0), 0.39, 0.11, "gunmetal")
	_cylinder(_stand, Vector3(0, 0.5, 0), 0.052, 0.85, "metal_stained")
	_box(_stand, Vector3(0, 1.2, 0), Vector3(0.45, 0.72, 0.27), "gunmetal")
	_cylinder(_stand, Vector3(0, 1.62, 0), 0.09, 0.18, "metal_stained")
	_sphere(_stand, Vector3(0, 1.81, 0), 0.163, "metal_stained")
	for side in [-1, 1]:
		var shoulder := _box(_stand, Vector3(side * 0.29, 1.44, 0), Vector3(0.18, 0.26, 0.28), "gunmetal")
		shoulder.rotation.z = side * 0.22
		_box(_stand, Vector3(side * 0.16, 1.54, 0), Vector3(0.1, 0.1, 0.38), "canvas")
		_box(_stand, Vector3(0, 1.26, side * 0.175), Vector3(0.48, 0.52, 0.11), "fabric_tech")
		_box(_stand, Vector3(side * 0.25, 1.14, 0), Vector3(0.065, 0.2, 0.36), "canvas")
	_box(_stand, Vector3(0, 1.414, 0.234), Vector3(0.41, 0.027, 0.012), "team_strip")
	for i in [-1, 0, 1]:
		_box(_stand, Vector3(i * 0.15, 1.17, 0.28), Vector3(0.135, 0.245, 0.105), "canvas")
		_box(_stand, Vector3(i * 0.15, 1.254, 0.34), Vector3(0.14, 0.08, 0.025), "fabric_tech")
		_box(_stand, Vector3(0, 1.24 + i * 0.08, -0.238), Vector3(0.42, 0.04, 0.025), "canvas")
	for i in HELMETS:
		var shell := _helmet(_stand, Vector3(0, 1.865, 0), i)
		shell.visible = i == _variant
		_helmets.append(shell)


func _helmet(parent: Node3D, pos: Vector3, style: int) -> Node3D:
	var shell := _pivot(parent, pos)
	var finish := "metal_painted" if style % 2 == 0 else "gunmetal"
	_sphere(shell, Vector3.ZERO, 0.205, finish, true)
	_box(shell, Vector3(0, -0.035, -0.12), Vector3(0.32, 0.1, 0.14), finish)
	match style:
		0:
			_box(shell, Vector3(0, 0, 0.165), Vector3(0.34, 0.035, 0.15), finish)
		1:
			_box(shell, Vector3(0, -0.05, 0.16), Vector3(0.35, 0.115, 0.08), "rubber")
			_box(shell, Vector3(0, 0.08, 0.17), Vector3(0.105, 0.12, 0.06), "metal_stained")
		2:
			_cylinder(shell, Vector3.ZERO, 0.255, 0.035, finish)
		3:
			for side in [-1, 1]:
				_box(shell, Vector3(side * 0.18, -0.05, 0), Vector3(0.08, 0.21, 0.18), finish)
			_box(shell, Vector3(0, 0.19, 0), Vector3(0.08, 0.07, 0.27), "metal_stained")
	return shell


func _terminal() -> void:
	# Local +Z faces into the room, clear of the east entry.
	var panel := _pivot(self, Vector3(-40.21, 1.5, -43.55), -PI / 2)
	_box(panel, Vector3(0, 0, 0.12), Vector3(1.42, 1.79, 0.24), "gunmetal")
	_box(panel, Vector3(0, 0.08, 0.25), Vector3(1.26, 1.39, 0.05), "rubber")
	_quad(panel, Vector3(0, 0.08, 0.279), Vector2(1.16, 1.29), "screen")
	_label(panel, Vector3(0, 0.54, 0.285), "LOADOUT", 0.0056, true)
	_quad(panel, Vector3(0, 0.388, 0.286), Vector2(0.94, 0.012), "lamp")
	_label(panel, Vector3(0, -0.075, 0.285), "ARMOR\nCAMO\nSIGHTS\nSKINS", 0.0045, true)
	for i in 5:
		_box(panel, Vector3(-0.44 + i * 0.22, -0.75, 0.26), Vector3(0.16, 0.084, 0.06), "metal_stained")
	_box(panel, Vector3(0, 1.58, 0.1), Vector3(2.43, 0.74, 0.2), "gunmetal")
	_box(panel, Vector3(0, 1.92, 0.21), Vector3(2.36, 0.04, 0.06), "lamp")
	_label(panel, Vector3(0, 1.58, 0.213), "LOCKER", 0.014, true)


func _display_rack() -> void:
	var rack := _pivot(self, Vector3(-40.22, 0, -46.84), -PI / 2)
	_box(rack, Vector3(0, 1.63, 0.05), Vector3(4, 1.91, 0.1), "gunmetal")
	_label(rack, Vector3(0, 2.36, 0.11), "01   /   HELMETS", 0.005)
	for i in HELMETS:
		var x := (i - 1.5) * 0.91
		_cylinder(rack, Vector3(x, 1.71, 0.28), 0.035, 0.4, "metal_stained").rotation.x = PI / 2
		_cylinder(rack, Vector3(x, 1.8, 0.45), 0.04, 0.2, "metal_stained")
		_helmet(rack, Vector3(x, 1.9, 0.45), i)
		_label(rack, Vector3(x, 1.5, 0.11), "0%d" % (i + 1), 0.003)
	_box(rack, Vector3(0, 0.84, 0.3), Vector3(3.9, 0.075, 0.6), "metal_stained")
	for i in SWATCHES.size():
		var key := "swatch_%d" % i
		_finish(key, SWATCHES[i])
		var sample := _pivot(rack, Vector3((i - 2.5) * 0.59, 1.09, 0.29))
		sample.rotation.x = -0.3
		_box(sample, Vector3.ZERO, Vector3(0.52, 0.46, 0.035), "rubber")
		_quad(sample, Vector3(0, 0, 0.02), Vector2(0.47, 0.41), key)


func _light(light: Light3D, pos: Vector3, color: Color, energy: float) -> void:
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.shadow_enabled = false
	add_child(light)
	_light_count += 1


func _lighting() -> void:
	for x in [-54, -49, -44]:
		for z in [-44, -38]:
			_box(self, Vector3(x, 4.87, z), Vector3(0.44, 0.23, 4), "gunmetal")
			for offset in [-0.105, 0.105]:
				_box(self, Vector3(x + offset, 4.74, z), Vector3(0.09, 0.055, 3.85), "fluorescent")
	_box(self, Vector3(-55, 3.1, -46), Vector3(0.55, 0.18, 0.55), "lamp")
	_cylinder(self, Vector3(-55, 4.1, -46), 0.024, 1.82, "gunmetal")
	var warm := OmniLight3D.new()
	warm.omni_range = 9.0
	_light(warm, Vector3(-55, 2.92, -46), AMBER, 1.2)
	var strip := OmniLight3D.new()
	strip.omni_range = 13.0
	_light(strip, Vector3(-49, 4.55, -38), Color.WHITE, 2.5)
	var spot := SpotLight3D.new()
	spot.rotation.x = -PI / 2
	spot.spot_angle = 26.0
	spot.spot_range = 6.0
	_cylinder(self, STATION + Vector3.UP * 4.65, 0.24, 0.2, "gunmetal")
	_cylinder(self, STATION + Vector3.UP * 4.54, 0.19, 0.025, "fluorescent")
	_light(spot, STATION + Vector3.UP * 4.49, Color.WHITE, 3.0)


static func self_test() -> bool:
	var room := new()
	room._build()
	var ok := room._locker_count == CALLSIGNS.size() and room._light_count == 3
	room.set_team("blue")
	ok = ok and room._materials["team_strip"].albedo_color.is_equal_approx(BLUE)
	room.set_team("red")
	ok = ok and room._materials["team_strip"].albedo_color.is_equal_approx(RED)
	for i in HELMETS:
		for j in HELMETS:
			ok = ok and room._helmets[j].visible == (i == j)
		room.next_helmet()
	ok = ok and room._helmets[0].visible
	var facing := room._stand.basis.z
	room._process(1.0)
	ok = ok and is_equal_approx(facing.angle_to(room._stand.basis.z), TURN_RATE)
	var brightness := room._materials["screen"].emission_energy_multiplier
	room.free()
	return ok and brightness >= SCREEN_MIN and brightness <= SCREEN_MAX
