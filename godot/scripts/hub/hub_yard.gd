extends Node3D
## Open yard. Each solid assembly owns its collision and local detail batches.

const RED := Color(0.69, 0.16, 0.16)
const BLUE := Color(0.18, 0.44, 0.82)
const RUST := Color(0.35, 0.2, 0.14)
const OLIVE := Color(0.30, 0.31, 0.27)
const STEEL := Color(0.16, 0.16, 0.17)
const AMBER := Color(0.85, 0.78, 0.63)
const FOG_SPEED := 0.05
const FOG_TRAVEL := 3.0
const FOG_ALPHA := 0.05
const SWAY_RATE := 1.65
const SWAY_ANGLE := 0.14
const LIGHT_ENERGY := 2.5
const LIGHT_RANGE := 14.0
const RING_ENERGY := 0.6
const WET_ROUGHNESS := 0.15
const SCATTER_SEED := 60142
const SIDES := [-1.0, 1.0]
const QUARTER := PI / 2.0
const MIN_PROPS := 80

var _materials: Dictionary[String, StandardMaterial3D] = {}
var _boxes: Dictionary = {}
var _banners: Array[Node3D] = []
var _fog: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _props := 0


func _ready() -> void:
	_build()
	print("HUB_YARD props=%d camps=2" % _props)


func _build() -> void:
	_rng.seed = SCATTER_SEED
	_palette()
	for side: float in SIDES:
		_camp(side)
		_approach(side)
		_north(side)
	_flush_boxes()


func _process(delta: float) -> void:
	_time += delta
	for i in _banners.size():
		var phase := _time * SWAY_RATE + i
		_banners[i].rotation.y = SWAY_ANGLE * (sin(phase) + 0.25 * sin(phase * 3.0))
	for i in _fog.size():
		var offset := pingpong(_time * FOG_SPEED + i, FOG_TRAVEL)
		_fog[i].position.x = offset - FOG_TRAVEL * 0.5


func _paint(key: String, tint: Color, roughness := 0.85) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.roughness = roughness
	_materials[key] = mat


func _palette() -> void:
	_paint("steel", STEEL, 0.48)
	_paint("olive", OLIVE)
	_paint("rust", RUST)
	_paint("oxide", Color(0.23, 0.12, 0.08))
	_paint("wood_pallet", Color(0.30, 0.23, 0.16))
	_paint("concrete", Color(0.36, 0.36, 0.35))
	_paint("canvas", Color(0.36, 0.34, 0.27))
	_paint("wrap", Color(0.39, 0.4, 0.36), 0.38)
	_paint("rubber", Color(0.065, 0.063, 0.06))
	_paint("track", Color(0.19, 0.18, 0.17))
	_paint("stripe", Color(0.68, 0.51, 0.29))
	_paint("paper", AMBER)
	_paint("stencil", Color(0.6, 0.57, 0.48))
	_paint("puddle", Color(0.105, 0.11, 0.115), WET_ROUGHNESS)
	_materials["puddle"].metallic = 0.0
	_paint("mist", Color(0.58, 0.58, 0.57, FOG_ALPHA))
	_materials["mist"].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials["mist"].cull_mode = BaseMaterial3D.CULL_DISABLED
	for team: String in ["red", "blue"]:
		var color := RED if team == "red" else BLUE
		_paint(team, color)
		_paint(team + "_ring", color)
		var ring := _materials[team + "_ring"]
		ring.emission_enabled = true
		ring.emission = color
		ring.emission_energy_multiplier = RING_ENERGY


func _part(title: String, x: float, z: float, yaw := 0.0, solid := true) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	_props += 1
	root.name = "%s_%d" % [title, _props]
	root.position = Vector3(x, 0, z)
	root.rotation.y = yaw
	add_child(root)
	return root


func _hit(root: Node3D, pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = pos
	col.rotation.y = yaw
	root.add_child(col)


func _mesh(root: Node3D, mesh: Mesh, pos: Vector3, key: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	node.material_override = _materials[key]
	node.set_meta("surface", key)
	root.add_child(node)
	return node


func _box(root: Node3D, pos: Vector3, size: Vector3, key: String, angles := Vector3.ZERO) -> void:
	if not _boxes.has(root):
		_boxes[root] = {}
	if not _boxes[root].has(key):
		_boxes[root][key] = []
	var basis := Basis.from_euler(angles) * Basis.from_scale(size)
	_boxes[root][key].append(Transform3D(basis, pos))


func _flush_boxes() -> void:
	var cube := BoxMesh.new()
	for root: Node3D in _boxes:
		for key: String in _boxes[root]:
			var transforms: Array = _boxes[root][key]
			if transforms.size() == 1:
				_mesh(root, cube, Vector3.ZERO, key).transform = transforms[0]
				continue
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = cube
			batch.instance_count = transforms.size()
			for i in transforms.size():
				batch.set_instance_transform(i, transforms[i])
			var node := MultiMeshInstance3D.new()
			node.multimesh = batch
			node.material_override = _materials[key]
			node.set_meta("surface", key)
			root.add_child(node)
	_boxes.clear()


func _beam(root: Node3D, a: Vector3, b: Vector3, width: float, key := "steel") -> void:
	var direction := (b - a).normalized()
	var rot := Quaternion(Vector3.UP, direction).get_euler()
	_box(root, (a + b) * 0.5, Vector3(width, a.distance_to(b), width), key, rot)


func _disc(root: Node3D, pos: Vector3, radius: float, height: float, key: String) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	cylinder.radial_segments = 32
	_mesh(root, cylinder, pos, key)


func _ring(root: Node3D, pos: Vector3, inner: float, outer: float, key: String) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 48
	torus.ring_segments = 10
	_mesh(root, torus, pos, key)


func _camp(s: float) -> void:
	var team := "red" if s < 0 else "blue"
	_spawn(s, team)
	_container(54 * s, 33 if s > 0 else 32, QUARTER * s, true, true)
	_container(46 * s, 55, PI, true, false)
	_container(35 * s, 55, 0, false, true)
	_bunker(34 * s, 32, -s * QUARTER)
	_bags_wall(33 * s, 45, QUARTER)
	_flood(38 * s, 36, s)
	_canopy(53 * s, 44)
	_generator(49 * s, 37, s)
	_pen(55 * s, 53)
	_pallet(40 * s, 50, true)
	_pallet(36 * s, 39, false)
	_drums(55 * s, 38, true)
	_drums(47 * s, 49, false)
	_tyres(32 * s, 50)
	_tyres(48 * s, 29)
	if s > 0:
		_tower()
	else:
		_container(-43, 31, 0, false, false)
	_tracks(50 * s, 46, 0.07 * s)
	_tracks(37 * s, 46, -0.18 * s)
	for p: Vector2 in [Vector2(33, 37), Vector2(41, 29), Vector2(43, 48), Vector2(51, 51)]:
		_water(s * p.x, p.y)
	for p: Vector2 in [Vector2(32, 29), Vector2(39, 32), Vector2(57, 29), Vector2(55, 48),
			Vector2(40, 44), Vector2(50, 56), Vector2(48, 41), Vector2(38, 55)]:
		_scatter(s * p.x, p.y)
	_mist(44 * s, 39, 20, 12)
	_mist(44 * s, 50, 21, 10)


func _approach(s: float) -> void:
	_container(27 * s, -26, -s * QUARTER, s < 0, false)
	_pallet(15 * s, -27, true)
	_drums(21 * s, -28, false)
	_bags_wall(15 * s, -20, QUARTER)
	_tyres(28 * s, -16)
	_pallet(27 * s, -9, false)
	_tracks(21 * s, -15, s * 0.12)
	for i in 3:
		var offset := 2.5 if i % 2 == 0 else -2.5
		_barrier((21 + offset) * s, -23 + 6 * i, signf(offset) * s * 0.32)
	_water(15 * s, -13)
	_water(22 * s, -8)
	_scatter(14 * s, -8)
	_scatter(28 * s, -21)
	_mist(21 * s, -18, 13, 19)


func _north(s: float) -> void:
	_pallet(12 * s, -54, false)
	_scatter(10 * s, -57)
	_container(20 * s, -55, 0, false, false)
	_drums(27 * s, -53, true)
	_barrier(34 * s, -55, -s * 0.2)
	_tyres(41 * s, -54)
	_container(48 * s, -54, PI, s > 0, false)
	_pallet(55 * s, -55, true)
	for x: float in [15, 24, 31, 38, 45, 53]:
		_scatter(x * s, -57 if x in [24, 31, 45] else -51)


func _spawn(s: float, team: String) -> void:
	var pad := _part("SpawnPad", 44 * s, 42, 0, false)
	_disc(pad, Vector3.UP * 0.015, 2, 0.03, "steel")
	_ring(pad, Vector3.UP * 0.031, 1.81, 1.87, team + "_ring")
	var pole := _part("Banner", 42 * s, 38.5)
	_disc(pole, Vector3.UP * 2.7, 0.06, 5.4, "steel")
	_disc(pole, Vector3.UP * 0.15, 0.36, 0.3, "concrete")
	_hit(pole, Vector3.UP * 2.7, Vector3(0.2, 5.4, 0.2))
	var pivot := Node3D.new()
	pivot.position.y = 4.5
	pole.add_child(pivot)
	_banners.append(pivot)
	for i in 6:
		var fold := 0.13 if i % 2 == 0 else -0.13
		var pos := Vector3(-s * (0.25 + i * 0.4), -i * 0.025, 0)
		_box(pivot, pos, Vector3(0.41, 1.48, 0.028), team, Vector3.UP * fold)
		_box(pivot, pos + Vector3.UP * 0.58, Vector3(0.41, 0.065, 0.04), "paper", Vector3.UP * fold)
	_plate(pole, Vector3(0, 2, 0.1), team)


# Split painted strokes leave stencil bridges in the digits 01 and 02.
func _plate(root: Node3D, pos: Vector3, team: String) -> void:
	_box(root, pos, Vector3(1.24, 0.84, 0.06), team)
	for digit in 2:
		var center := pos + Vector3(-0.26 + digit * 0.52, 0, 0.036)
		for sign_y: float in SIDES:
			if digit == 0 or team == "blue":
				_box(root, center + Vector3.UP * sign_y * 0.29, Vector3(0.29, 0.06, 0.01), "paper")
			for sign_x: float in SIDES:
				if digit == 1 and sign_x != (1.0 if team == "red" else sign_y):
					continue
				_box(root, center + Vector3(0.17 * sign_x, 0.14 * sign_y, 0), Vector3(0.06, 0.23, 0.01), "paper")
		if digit == 1 and team == "blue":
			_box(root, center, Vector3(0.29, 0.06, 0.01), "paper")


func _container(x: float, z: float, yaw: float, stacked: bool, opened: bool) -> void:
	var root := _part("Freight", x, z, yaw)
	for level in (2 if stacked else 1):
		var base := Vector3.UP * level * 2.6
		var key := "rust" if (x < 0) != (level > 0) else "olive"
		var ajar := opened and level == 0
		if not ajar:
			_hit(root, base + Vector3.UP * 1.3, Vector3(6, 2.6, 2.4))
		for y: float in [0.06, 2.54]:
			var deck := base + Vector3.UP * y
			_box(root, deck, Vector3(6, 0.12, 2.4), "steel")
			if ajar:
				_hit(root, deck, Vector3(6, 0.12, 2.4))
		var end := base + Vector3(-2.94, 1.3, 0)
		_box(root, end, Vector3(0.12, 2.36, 2.35), key)
		if ajar:
			_hit(root, end, Vector3(0.12, 2.36, 2.35))
		for s: float in SIDES:
			var wall := base + Vector3(0, 1.3, s * 1.12)
			_box(root, wall, Vector3(6, 2.36, 0.1), key)
			if ajar:
				_hit(root, wall, Vector3(6, 2.36, 0.16))
			for i in 24:
				var rib := wall + Vector3(i * 0.25 - 2.875, 0, s * 0.06)
				_box(root, rib, Vector3(0.115, 2.36, 0.06), key)
				if _rng.randf() < 0.32:
					var h := _rng.randf_range(0.18, 1.35)
					_box(root, rib + Vector3(0.02, 1.18 - h / 2, s * 0.032), Vector3(0.038, h, 0.01), "oxide")
			for i in 9:
				var mark := wall + Vector3(-2.5 + i * 0.095, 0.76, s * 0.102)
				_box(root, mark, Vector3(0.035 if i % 3 else 0.07, 0.18, 0.01), "stencil")
			var door := base + Vector3(2.94, 1.3, s * 0.59)
			var angle := -s * 1.86 if ajar else 0.0
			if ajar:
				door = base + Vector3(3, 1.3, s * 1.18) + Vector3(0, 0, -s * 0.59).rotated(Vector3.UP, angle)
				_hit(root, door, Vector3(0.1, 2.36, 1.18), angle)
			_box(root, door, Vector3(0.1, 2.36, 1.17), key, Vector3.UP * angle)
			for offset: float in SIDES:
				var bar := door + Vector3(0.09, 0, offset * 0.31).rotated(Vector3.UP, angle)
				_box(root, bar, Vector3(0.06, 2.31, 0.06), "steel", Vector3.UP * angle)
				_box(root, bar + Vector3.DOWN * 0.4, Vector3(0.08, 0.06, 0.29), "steel", Vector3.UP * angle)


func _pallet(x: float, z: float, loaded: bool) -> void:
	var root := _part("Pallet", x, z, _rng.randf_range(-0.3, 0.3))
	for layer in (1 if loaded else 3):
		var base := Vector3.UP * layer * 0.18
		for i in 3:
			_box(root, base + Vector3(i * 0.6 - 0.6, 0.06, 0), Vector3(0.11, 0.12, 1.15), "wood_pallet")
		for i in 7:
			_box(root, base + Vector3(0, 0.15, i * 0.17 - 0.51), Vector3(1.45, 0.06, 0.14), "wood_pallet")
	if loaded:
		for i in 6:
			_box(root, Vector3(0, 0.28 + i * 0.2, 0), Vector3(1.29, 0.197, 1.08), "wrap")
		for s: float in SIDES:
			_box(root, Vector3(0.42 * s, 0.78, 0), Vector3(0.06, 1.22, 1.1), "steel")
		_box(root, Vector3(0, 1, 0.55), Vector3(0.4, 0.21, 0.015), "paper")
	var height := 1.39 if loaded else 0.54
	_hit(root, Vector3.UP * height * 0.5, Vector3(1.45, height, 1.15))


func _barrier(x: float, z: float, yaw: float) -> void:
	var root := _part("Jersey", x, z, yaw)
	_box(root, Vector3.UP * 0.12, Vector3(4, 0.24, 0.8), "concrete")
	_box(root, Vector3.UP * 0.59, Vector3(4, 0.82, 0.32), "concrete")
	for s: float in SIDES:
		_box(root, Vector3(0, 0.35, 0.21 * s), Vector3(4, 0.43, 0.17), "concrete", Vector3.RIGHT * -s * 0.55)
		for i in 11:
			var p := Vector3(i * 0.35 - 1.75, 0.78, s * 0.164)
			_box(root, p, Vector3(0.16, 0.36, 0.006), "stripe", Vector3.BACK * -0.42)
			_box(root, p + Vector3(0, _rng.randf_range(-0.1, 0.1), s * 0.005), Vector3(0.11, 0.027, 0.006), "concrete")
	_hit(root, Vector3.UP * 0.5, Vector3(4, 1, 0.52))


func _bags(root: Node3D, start: Vector3, yaw: float, count: int, rows: int) -> void:
	var axis := Vector3.RIGHT.rotated(Vector3.UP, yaw)
	for row in rows:
		for i in count:
			var dx := (i - (count - 1) * 0.5) * 0.77 + (row % 2) * 0.16
			var pos := start + axis * dx + Vector3.UP * (0.115 + row * 0.215)
			var bag := SphereMesh.new()
			bag.radial_segments = 12
			bag.rings = 5
			var node := _mesh(root, bag, pos, "canvas" if (i + row) % 3 else "olive")
			node.scale = Vector3(0.92, 0.28, 0.58)
			node.rotation.y = yaw + _rng.randf_range(-0.1, 0.1)
	var h := rows * 0.215
	_hit(root, start + Vector3.UP * h * 0.5, Vector3(count * 0.77, h, 0.52), yaw)


func _bags_wall(x: float, z: float, yaw: float) -> void:
	_bags(_part("Sandbags", x, z, yaw), Vector3.ZERO, 0, 5, 4)


func _bunker(x: float, z: float, yaw: float) -> void:
	var root := _part("Bunker", x, z, yaw)
	_bags(root, Vector3(0, 0, 1.5), 0, 6, 5)
	for s: float in SIDES:
		_bags(root, Vector3(2 * s, 0, -0.34), QUARTER, 4, 10)
	for i in 12:
		_box(root, Vector3(0, 2.21, i * 0.33 - 1.94), Vector3(4.9, 0.16, 0.32), "wood_pallet")
	_hit(root, Vector3(0, 2.21, -0.12), Vector3(4.9, 0.16, 4))


func _canopy(x: float, z: float) -> void:
	var root := _part("FieldHQ", x, z)
	for s: float in SIDES:
		for t: float in SIDES:
			var post := Vector3(2.8 * s, 1.55, 2.2 * t)
			_box(root, post, Vector3(0.09, 3.1, 0.09), "steel")
			_hit(root, post, Vector3(0.12, 3.1, 0.12))
			_box(root, Vector3(s * 0.96, 0.4, t * 0.42), Vector3(0.08, 0.8, 0.08), "steel")
		# Two slopes meet at the low seam. Scraps break up the net silhouette.
		var tilt := Vector3.BACK * s * 0.16
		_box(root, Vector3(1.55 * s, 2.85, 0), Vector3(3.16, 0.045, 5), "olive", tilt)
		for i in 16:
			var dx := _rng.randf_range(0.3, 2.8)
			var patch := Vector3(s * dx, 2.6 + dx * 0.16, _rng.randf_range(-2.3, 2.3))
			_box(root, patch, Vector3(0.54, 0.062, 0.36), "canvas" if i % 2 else "steel", tilt)
	_hit(root, Vector3.UP * 2.85, Vector3(6.2, 0.18, 5))
	_box(root, Vector3.UP * 0.83, Vector3(2.2, 0.08, 1.1), "wood_pallet")
	_hit(root, Vector3.UP * 0.44, Vector3(2.2, 0.88, 1.1))
	_box(root, Vector3(-0.65, 1.06, 0), Vector3(0.57, 0.38, 0.35), "steel")
	_box(root, Vector3(-0.86, 1.55, 0), Vector3(0.022, 0.7, 0.022), "rubber")
	for i in 6:
		_box(root, Vector3(-0.84 + i * 0.05, 1.07, 0.18), Vector3(0.025, 0.22, 0.02), "rubber")
	_box(root, Vector3(-0.48, 1.13, 0.18), Vector3(0.12, 0.055, 0.02), "paper")
	_box(root, Vector3(0.31, 0.88, 0), Vector3(1.06, 0.01, 0.76), "paper")
	for i in 5:
		_box(root, Vector3(i * 0.19 - 0.08, 0.89, 0), Vector3(0.009, 0.004, 0.7), "olive")
	_beam(root, Vector3(-0.12, 0.9, 0.3), Vector3(0.65, 0.9, -0.21), 0.02, "rust")


func _flood(x: float, z: float, s: float) -> void:
	var root := _part("Floodlight", x, z, s * 0.6)
	for i in 3:
		_beam(root, Vector3.UP * 1.4, Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 3) * 0.8, 0.07)
	_disc(root, Vector3.UP * 2.5, 0.06, 3.5, "steel")
	_hit(root, Vector3.UP * 2.1, Vector3(0.32, 4.2, 0.32))
	var tilt := Vector3.RIGHT * 0.52
	_box(root, Vector3.UP * 4.32, Vector3(1.52, 0.76, 0.29), "steel", tilt)
	for i in 4:
		_box(root, Vector3(i * 0.35 - 0.525, 4.24, 0.14), Vector3(0.31, 0.61, 0.05), "paper", tilt)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 3.94, 0.57)
	light.light_color = Color(0.91, 0.9, 0.86)
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_RANGE
	light.shadow_enabled = s > 0
	root.add_child(light)


func _tower() -> void:
	var root := _part("WatchTower", 44, 32)
	for s: float in SIDES:
		for t: float in SIDES:
			var leg := Vector3(1.55 * s, 3.32, 1.55 * t)
			_box(root, leg, Vector3(0.19, 6.64, 0.19), "steel")
			_hit(root, leg, Vector3(0.19, 6.64, 0.19))
			_beam(root, Vector3(1.55 * t, 0.24, 1.55 * s), Vector3(-1.55 * t, 4, 1.55 * s), 0.11)
		for y: float in [4.67, 5.18]:
			_box(root, Vector3(0, y, s * 1.55), Vector3(3.2, 0.08, 0.08), "steel")
			_box(root, Vector3(s * 1.55, y, 0), Vector3(0.08, 0.08, 3.2), "steel")
		_hit(root, Vector3(0, 4.7, s * 1.55), Vector3(3.2, 1, 0.08))
		_hit(root, Vector3(s * 1.55, 4.7, 0), Vector3(0.08, 1, 3.2))
		_box(root, Vector3(s * 0.34, 2.1, 1.95), Vector3(0.075, 4.2, 0.075), "steel")
	for i in 13:
		_box(root, Vector3(0, 0.3 + i * 0.31, 1.95), Vector3(0.7, 0.06, 0.06), "steel")
	_box(root, Vector3.UP * 4.1, Vector3(3.8, 0.2, 3.8), "wood_pallet")
	_hit(root, Vector3.UP * 4.1, Vector3(3.8, 0.2, 3.8))
	_box(root, Vector3.UP * 6.64, Vector3(4.1, 0.16, 4.1), "olive")
	_hit(root, Vector3.UP * 6.64, Vector3(4.1, 0.16, 4.1))
	_plate(root, Vector3(0, 4.73, 1.64), "blue")


func _pen(x: float, z: float) -> void:
	var root := _part("WirePen", x, z)
	for s: float in SIDES:
		for i in 3:
			var post := Vector3(s * 2, 1.1, i * 2.0 - 2)
			_box(root, post, Vector3(0.08, 2.2, 0.08), "steel")
		_hit(root, Vector3(2 * s, 1, 0), Vector3(0.08, 2, 4))
		_hit(root, Vector3(0, 1, 2 * s), Vector3(4, 2, 0.08))
		for i in 10:
			var y := 0.2 * (i + 1)
			_box(root, Vector3(2 * s, y, 0), Vector3(0.017, 0.017, 4), "steel")
			_box(root, Vector3(0, y, 2 * s), Vector3(4, 0.017, 0.017), "steel")
	_pallet(x, z, true)


func _drums(x: float, z: float, tipped: bool) -> void:
	var root := _part("Drums", x, z)
	for i in 3:
		var down := tipped and i == 2
		var drum := Node3D.new()
		drum.position = Vector3(0.78 * i - 0.78, 0.32 if down else 0.48, 0.1 * i)
		drum.rotation.x = QUARTER if down else 0.0
		root.add_child(drum)
		_disc(drum, Vector3.ZERO, 0.3, 0.96, "olive" if i == 1 else "steel")
		for h: float in [-0.46, -0.17, 0.17, 0.46]:
			_disc(drum, Vector3.UP * h, 0.317, 0.033, "rubber" if i == 1 else "rust")
		_disc(drum, Vector3(0.18, 0.49, 0), 0.05, 0.03, "steel")
		_hit(root, drum.position, Vector3(0.62, 0.64, 0.96) if down else Vector3(0.62, 0.96, 0.62))


func _tyres(x: float, z: float) -> void:
	var root := _part("Tyres", x, z)
	for i in 4:
		_ring(root, Vector3(0.025 * i, 0.12 + i * 0.24, 0), 0.22, 0.46, "rubber")
	_hit(root, Vector3.UP * 0.48, Vector3(0.86, 0.96, 0.86))


func _generator(x: float, z: float, s: float) -> void:
	var root := _part("Generator", x, z)
	_box(root, Vector3.UP * 0.54, Vector3(1.9, 1.08, 1.1), "olive")
	_hit(root, Vector3.UP * 0.54, Vector3(1.9, 1.08, 1.1))
	for i in 12:
		_box(root, Vector3(i * 0.09 - 0.5, 0.54, 0.56), Vector3(0.06, 0.68, 0.035), "steel")
	for t: float in SIDES:
		_box(root, Vector3(0, 0.54 + t * 0.5, 0), Vector3(2, 0.12, 1.2), "steel")
		var pos := Vector3(1.31 * s, 0.27, 0.26 * t)
		_box(root, pos, Vector3(0.28, 0.54, 0.4), "olive")
		_hit(root, pos, Vector3(0.28, 0.54, 0.4))
		_box(root, pos + Vector3.UP * 0.31, Vector3(0.07, 0.09, 0.25), "steel")
		_disc(root, pos + Vector3(0, 0.3, 0.16), 0.05, 0.06, "rubber")
	var lead := Vector3(-s, 0.25, 0)
	for point: Vector3 in [Vector3(-1.4 * s, 0.03, 0.28), Vector3(-4 * s, 0.03, -0.5),
			Vector3(-7 * s, 0.03, -0.4), Vector3(-11 * s, 0.03, -1)]:
		_beam(root, lead, point, 0.045, "rubber")
		lead = point


func _quad(root: Node3D, pos: Vector3, size: Vector2, key: String, angle: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var node := _mesh(root, quad, pos, key)
	node.rotation = Vector3(-QUARTER, angle, 0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _water(x: float, z: float) -> void:
	var root := _part("Puddle", x, z, _rng.randf_range(-0.4, 0.4), false)
	for i in 4:
		var pos := Vector3(i * 0.56 - 0.84, 0.007 + i * 0.001, _rng.randf_range(-0.24, 0.24))
		_quad(root, pos, Vector2(0.86, _rng.randf_range(0.6, 1.7)), "puddle", _rng.randf_range(-0.25, 0.25))


func _tracks(x: float, z: float, yaw: float) -> void:
	var root := _part("Treads", x, z, yaw, false)
	for s: float in SIDES:
		for i in 44:
			if _rng.randf() > 0.12:
				var pos := Vector3(0.85 * s, 0.003, i * 0.22 - 4.8)
				_box(root, pos, Vector3(0.32, 0.003, 0.13), "track", Vector3.UP * s * 0.24)


func _scatter(x: float, z: float) -> void:
	var root := _part("Rubble", x, z, 0, false)
	for i in 14:
		var r := _rng.randf_range(0.055, 0.24)
		var pos := Vector3(_rng.randf_range(-0.6, 0.6), r * 0.24, _rng.randf_range(-0.45, 0.45))
		_box(root, pos, Vector3(r, r * 0.7, r * 1.2), "concrete", Vector3(0.3, i, 0.1))
	for i in 4:
		var scrap := Vector3(_rng.randf_range(-1, 1), 0.012, _rng.randf_range(-0.85, 0.85))
		_quad(root, scrap, Vector2(0.14, 0.22), "stencil", _rng.randf_range(0, PI))


func _mist(x: float, z: float, width: float, depth: float) -> void:
	var root := _part("GroundFog", x, z, 0, false)
	var sheet := _quad(root, Vector3.UP * 0.24, Vector2(width, depth), "mist", 0)
	sheet.rotation.x += 0.018
	_fog.append(sheet)


static func self_test() -> bool:
	var yard = load("res://scripts/hub/hub_yard.gd").new()
	yard._build()
	yard._process(1.0)
	var ok: bool = yard._props >= MIN_PROPS and yard._banners.size() == 2 and yard._fog.size() == 6
	yard.free()
	return ok
