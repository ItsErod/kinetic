extends Node3D
## Range shell and dressing. The hub owns the floor, firing line and live targets.

const STATIONS := [-8.0, -4.0, 0.0, 4.0, 8.0]
const BAY_COUNT := 4
const BAY_LENGTH := 8.0
const ENTRY_Z := 28.0
const WALL_X := 14.0
const HEIGHT := 6.0
const THICKNESS := 0.4
const BENCH_Z := 29.2
const STRIP_COLOR := Color(1.0, 0.93, 0.82)
const LIGHT_ENERGY := 1.5
const LIGHT_RANGE := 16.0
const BRASS_COUNT := 120
const SCATTER_SEED := 41073
const PAINT := Color(0.75, 0.55, 0.2)
const WHITE := Color(0.79, 0.78, 0.73)
const STEEL := Color(0.16, 0.16, 0.17)
const OLIVE := Color(0.30, 0.31, 0.27)
const RUBBER := Color(0.075, 0.075, 0.08)
const TRIM := Color(0.32, 0.32, 0.31)
const LANE := AABB(Vector3(-10, 0, 30), Vector3(20, HEIGHT, 28))

var _materials: Dictionary[String, StandardMaterial3D] = {}
var _boxes: Dictionary[Vector3, BoxMesh] = {}
var _props := 0
var _lights := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = SCATTER_SEED
	_palette()
	_shell()
	_backstop()
	_booths()
	_floor_marks()
	_spares()
	_store()
	_clock_and_monitor()
	print("ROOM_RANGE props=%d lights=%d" % [_props, _lights])


func _palette() -> void:
	_finish("concrete_wall", Color(0.37, 0.37, 0.36))
	_finish("gunmetal", STEEL, 0.68)
	_finish("metal_stained", TRIM, 0.55)
	_finish("metal_painted", OLIVE, 0.32)
	_finish("wood_pallet", Color(0.30, 0.23, 0.16))
	_finish("rubber", RUBBER)
	_finish("fabric_tech", Color(0.39, 0.36, 0.28))
	_finish("amber", PAINT)
	_finish("worn_paint", Color(0.49, 0.42, 0.25))
	_finish("brass", Color(0.55, 0.45, 0.22), 0.62)
	_finish("glass_dirty", Color(0.43, 0.42, 0.37), 0.42)
	_finish("dial", WHITE)
	_finish("diffuser", STRIP_COLOR, 0.0, 2.2)
	_finish("phosphor", Color(0.52, 0.54, 0.53), 0.0, 0.42)
	_finish("paper", Color.WHITE)
	# The print needs the single UV rectangle of the paper quad.
	_materials["paper"].uv1_triplanar = false
	_materials["paper"].albedo_texture = _target_print()


func _finish(key: String, tint: Color, metal: float = 0.0, glow: float = 0.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.uv1_triplanar = true
	mat.metallic = metal
	mat.roughness = 0.88 - metal * 0.52
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = glow
	_materials[key] = mat


func _mesh(geometry: Mesh, pos: Vector3, surface: String, angles := Vector3.ZERO) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = geometry
	item.position = pos
	item.rotation_degrees = angles
	item.material_override = _materials[surface]
	item.set_meta("surface", surface)
	add_child(item)
	_props += 1
	return item


func _box(pos: Vector3, size: Vector3, surface: String, angles := Vector3.ZERO) -> void:
	if not _boxes.has(size):
		var cube := BoxMesh.new()
		cube.size = size
		_boxes[size] = cube
	_mesh(_boxes[size], pos, surface, angles)


func _solid(pos: Vector3, size: Vector3, surface: String) -> void:
	_box(pos, size, surface)
	var body := StaticBody3D.new()
	body.position = pos
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)


func _drum(pos: Vector3, radius: float, length: float, surface: String, angles := Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 20
	mesh.rings = 1
	_mesh(mesh, pos, surface, angles)


func _quad(pos: Vector3, size: Vector2, surface: String, angles: Vector3) -> void:
	var sheet := QuadMesh.new()
	sheet.size = size
	_mesh(sheet, pos, surface, angles).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _label(pos: Vector3, caption: String, scale_px: float, tint := WHITE) -> void:
	var label := Label3D.new()
	label.text = caption
	label.pixel_size = scale_px
	label.outline_size = 0
	label.modulate = tint
	label.shaded = true
	label.position = pos
	label.rotation.y = PI
	label.set_meta("surface", "lettering")
	add_child(label)
	_props += 1


func _sign(pos: Vector3, caption: String, width: float) -> void:
	_box(pos, Vector3(width, 0.53, 0.09), "gunmetal")
	_box(pos + Vector3(0, -0.2, -0.05), Vector3(width, 0.035, 0.012), "amber")
	_label(pos + Vector3(0, 0.035, -0.055), caption, 0.009)


func _shell() -> void:
	var depth := BAY_LENGTH * BAY_COUNT
	var mid_z := ENTRY_Z + depth * 0.5
	for side in [-1.0, 1.0]:
		var x: float = side * WALL_X
		_solid(Vector3(x, HEIGHT * 0.5, mid_z), Vector3(THICKNESS, HEIGHT, depth), "concrete_wall")
		_box(Vector3(side * 13.74, 0.28, mid_z), Vector3(0.14, 0.56, depth), "gunmetal")
		for y in [3.7, 3.84, 4.02]:
			_drum(Vector3(side * 13.61, y, mid_z), 0.045, depth, "gunmetal", Vector3(90, 0, 0))
		for z in range(29, 60, 4):
			_box(Vector3(side * 13.76, 3, z), Vector3(0.1, HEIGHT, 0.17), "metal_stained")
			_box(Vector3(side * 13.59, 3.86, z), Vector3(0.22, 0.55, 0.1), "metal_painted")
	_solid(Vector3(0, HEIGHT * 0.5, ENTRY_Z + depth), Vector3(27.6, HEIGHT, THICKNESS), "concrete_wall")
	_box(Vector3(0, HEIGHT + 0.15, mid_z), Vector3(28.4, 0.3, depth), "concrete_wall")
	for bay in BAY_COUNT:
		var z := ENTRY_Z + BAY_LENGTH * bay
		_ceiling_strip(z + 2.5)
		_baffle(z + 6.0)
	_sign(Vector3(-11.9, 4.9, ENTRY_Z), "CEASE FIRE", 3.45)
	_sign(Vector3(11.9, 4.9, ENTRY_Z), "EYES AND EARS", 3.45)
	for x in [-11.9, 11.9]:
		_box(Vector3(x, 5.58, ENTRY_Z), Vector3(0.08, 0.84, 0.08), "gunmetal")


func _ceiling_strip(z: float) -> void:
	_box(Vector3(0, 5.94, z), Vector3(16.5, 0.12, 0.76), "gunmetal")
	for offset in [-0.31, 0.31]:
		_box(Vector3(0, 5.82, z + offset), Vector3(16.5, 0.14, 0.12), "metal_stained")
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_box(Vector3(x, 5.845, z), Vector3(3.92, 0.08, 0.47), "diffuser")
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 4.65, z)
	lamp.light_color = STRIP_COLOR
	lamp.light_energy = LIGHT_ENERGY
	lamp.omni_range = LIGHT_RANGE
	lamp.shadow_enabled = false
	add_child(lamp)
	_lights += 1


func _baffle(z: float) -> void:
	var tilt := Vector3(-33, 0, 0)
	for x in [-12, -4, 4, 12]:
		_box(Vector3(x, 5.65, z - 0.24), Vector3(0.11, 0.7, 0.12), "metal_stained")
	for x in [-10, -6, -2, 2, 6, 10]:
		_box(Vector3(x, 5, z), Vector3(3.98, 1.33, 0.15), "gunmetal", tilt)
	_box(Vector3(0, 4.45, z + 0.36), Vector3(24.1, 0.1, 0.21), "metal_stained", tilt)


func _backstop() -> void:
	# All ground dressing sits beyond the far edge of the playable strip.
	for i in range(-6, 7):
		var x := i * 2.0
		_box(Vector3(x, 2.7, 59.14), Vector3(1.97, 4.6, 0.24), "gunmetal", Vector3(-12, 0, 0))
		_box(Vector3(x, 4.93, 58.6), Vector3(1.97, 0.14, 0.32), "metal_stained")
		for j in 4:
			var chunk_x := x - 0.75 + j * 0.5
			var h := _rng.randf_range(0.85, 1.5)
			_box(Vector3(chunk_x, h * 0.5, 59.03), Vector3(0.48, h, 0.57), "rubber",
				Vector3(_rng.randf_range(-9, 9), 0, 0))
	var bag := SphereMesh.new()
	bag.radial_segments = 12
	bag.rings = 6
	for row in 3:
		for i in 26:
			var x := -12.7 + i + 0.39 * (row % 2)
			var pos := Vector3(x, 0.125 + row * 0.205, 58.41 + row * 0.04)
			var sack := _mesh(bag, pos, "fabric_tech", Vector3(0, _rng.randf_range(-7, 7), 0))
			sack.scale = Vector3(1.09, 0.27, 0.63)


func _booths() -> void:
	# End the panels before the hub's existing firing line.
	for x in [-10, -6, -2, 2, 6, 10]:
		_solid(Vector3(x, 0.57, 28.9), Vector3(0.14, 1.14, 1.79), "gunmetal")
		_box(Vector3(x, 1.16, 28.9), Vector3(0.19, 0.06, 1.8), "metal_stained")
		_box(Vector3(x, 0.98, 27.995), Vector3(0.14, 0.12, 0.025), "amber")
	for i in STATIONS.size():
		var x: float = STATIONS[i]
		_sign(Vector3(x, 4.9, ENTRY_Z), "LANE %d" % (i + 1), 1.93)
		for side in [-1.0, 1.0]:
			_box(Vector3(x + side * 0.73, 5.57, ENTRY_Z), Vector3(0.04, 0.88, 0.04), "gunmetal")
			_solid(Vector3(x + side * 0.82, 0.425, BENCH_Z), Vector3(0.09, 0.85, 0.57), "gunmetal")
		_solid(Vector3(x, 0.91, BENCH_Z), Vector3(2.08, 0.12, 0.72), "wood_pallet")
		_box(Vector3(x, 0.82, BENCH_Z), Vector3(2, 0.065, 0.68), "metal_stained")
		_box(Vector3(x, 0.976, BENCH_Z), Vector3(1.25, 0.012, 0.55), "rubber")
		_earmuffs(Vector3(x - 0.78, 0.9, BENCH_Z - 0.45))
		_glasses(Vector3(x + 0.33, 1.012, BENCH_Z - 0.12))


func _earmuffs(p: Vector3) -> void:
	_box(p, Vector3(0.028, 0.03, 0.2), "metal_stained")
	_box(p + Vector3(0, 0.025, -0.09), Vector3(0.028, 0.07, 0.028), "metal_stained")
	_box(p + Vector3(0, 0.028, 0), Vector3(0.19, 0.03, 0.06), "rubber")
	for side in [-1.0, 1.0]:
		var arm := p + Vector3(side * 0.1, -0.061, 0)
		_box(arm, Vector3(0.023, 0.2, 0.053), "gunmetal", Vector3(0, 0, side * 8))
		var cup := p + Vector3(side * 0.109, -0.17, 0)
		_drum(cup, 0.076, 0.061, "amber", Vector3(0, 0, 90))
		_drum(cup - Vector3(side * 0.039, 0, 0), 0.069, 0.032, "rubber", Vector3(0, 0, 90))


func _glasses(p: Vector3) -> void:
	_box(p + Vector3(0, 0.025, 0), Vector3(0.18, 0.012, 0.017), "rubber")
	for side in [-1.0, 1.0]:
		_box(p + Vector3(side * 0.044, 0, 0), Vector3(0.078, 0.053, 0.012),
			"glass_dirty", Vector3(0, -side * 9, 0))
		_box(p + Vector3(side * 0.085, 0.005, 0.068), Vector3(0.012, 0.012, 0.15),
			"gunmetal", Vector3(17, 0, 0))


func _floor_marks() -> void:
	for x in [-10, -6, -2, 2, 6, 10]:
		var z := 30.2
		while z < 57.8:
			var length := minf(_rng.randf_range(0.4, 2.5), 57.8 - z)
			var paint := "worn_paint" if _rng.randf() < 0.55 else "amber"
			_quad(Vector3(x, 0.008, z + length * 0.5), Vector2(_rng.randf_range(0.055, 0.082), length),
				paint, Vector3(-90, 0, 0))
			z += length + _rng.randf_range(0.012, 0.14)
	var shell := CylinderMesh.new()
	shell.top_radius = 0.009
	shell.bottom_radius = 0.009
	shell.height = 0.046
	shell.radial_segments = 8
	shell.rings = 1
	var scatter := MultiMesh.new()
	scatter.transform_format = MultiMesh.TRANSFORM_3D
	scatter.mesh = shell
	scatter.instance_count = BRASS_COUNT
	for i in BRASS_COUNT:
		var x: float = STATIONS[i % STATIONS.size()] + _rng.randf_range(0.42, 1.72)
		var pos := Vector3(x, 0.01, _rng.randf_range(27.11, 28.78))
		var basis := Basis(Vector3.RIGHT, PI * 0.5).rotated(Vector3.UP, _rng.randf_range(0, TAU))
		scatter.set_instance_transform(i, Transform3D(basis, pos))
	var brass := MultiMeshInstance3D.new()
	brass.multimesh = scatter
	brass.material_override = _materials["brass"]
	brass.set_meta("surface", "brass")
	brass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(brass)
	_props += BRASS_COUNT


func _target_print() -> ImageTexture:
	var paper := Image.create(128, 192, false, Image.FORMAT_RGB8)
	paper.fill(WHITE)
	for y in range(9, 182):
		for x in range(12, 116):
			var dx := absf(x - 63.5)
			var head := Vector2(dx, (y - 37) * 0.79).length() < 20.0
			var torso := y >= 65 and dx <= minf(46.0, 19.0 + (y - 65) * 1.4)
			if head or torso or (dx < 13 and y >= 45):
				var radius := Vector2(dx, y - 116).length()
				var ring := radius < 44 and fmod(radius, 10.0) < 1.6
				paper.set_pixel(x, y, WHITE if ring else RUBBER)
	paper.generate_mipmaps()
	return ImageTexture.create_from_image(paper)


func _spares() -> void:
	# One double carrier rail and three singles, all below the side aisle height limit.
	for x in [-12, 12]:
		for z in [40, 50]:
			_box(Vector3(x, 0.05, z), Vector3(1.69, 0.1, 0.43), "gunmetal")
			_box(Vector3(x, 1.15, z), Vector3(1.76, 0.07, 0.09), "metal_stained")
			for side in [-1, 1]:
				_box(Vector3(x + side * 0.79, 0.6, z), Vector3(0.05, 1.1, 0.05), "gunmetal")
			var offsets := [-0.37, 0.37] if x == -12 and z == 40 else [0.0]
			for offset in offsets:
				var center := Vector3(x + offset, 0.65, z)
				_box(center, Vector3(0.65, 0.96, 0.034), "wood_pallet")
				_quad(center + Vector3(0, 0, -0.02), Vector2(0.6, 0.9), "paper", Vector3(0, 180, 0))
				_box(center + Vector3(0, 0.46, -0.04), Vector3(0.18, 0.08, 0.05), "gunmetal")


func _store() -> void:
	for i in 4:
		var p := Vector3(10.8 + (i % 2) * 0.56, 0.145 + floorf(i / 2.0) * 0.33, 28.3)
		_box(p, Vector3(0.51, 0.29, 0.29), "metal_painted")
		_box(p + Vector3(0, 0.15, 0), Vector3(0.53, 0.04, 0.31), "gunmetal")
		_box(p + Vector3(0, 0, -0.15), Vector3(0.17, 0.058, 0.01), "worn_paint")
		for side in [-1, 1]:
			_box(p + Vector3(side * 0.19, 0.11, -0.16), Vector3(0.045, 0.1, 0.02), "metal_stained")
	# Simple silhouettes in a freestanding rack behind the line.
	_box(Vector3(12.6, 0.08, 28.4), Vector3(1.85, 0.16, 0.66), "gunmetal")
	for x in [11.75, 13.45]:
		_box(Vector3(x, 0.5, 28.57), Vector3(0.075, 1, 0.08), "gunmetal")
	_box(Vector3(12.6, 0.81, 28.52), Vector3(1.76, 0.13, 0.11), "metal_stained")
	for i in 5:
		var x := 12.0 + i * 0.3
		_box(Vector3(x, 0.41, 28.33), Vector3(0.11, 0.56, 0.16), "rubber", Vector3(8, 0, 0))
		_box(Vector3(x, 0.88, 28.4), Vector3(0.055, 0.56, 0.055), "gunmetal", Vector3(8, 0, 0))
		_box(Vector3(x - 0.075, 0.54, 28.34), Vector3(0.14, 0.095, 0.08), "gunmetal", Vector3(0, 0, 26))
	# Mop pail with a rolled lip and leaning handle.
	_drum(Vector3(-12.6, 0.2, 29), 0.23, 0.4, "metal_painted")
	_drum(Vector3(-12.6, 0.4, 29), 0.25, 0.05, "metal_stained")
	_drum(Vector3(-12.6, 0.427, 29), 0.21, 0.01, "rubber")
	_drum(Vector3(-12.7, 0.78, 29), 0.023, 0.82, "wood_pallet", Vector3(0, 0, 15))
	# Stool on its side, seat resting on its rim.
	_drum(Vector3(-11.3, 0.26, 28), 0.26, 0.08, "wood_pallet", Vector3(90, 0, 0))
	for side in [-1, 1]:
		for y in [0.089, 0.431]:
			_box(Vector3(-11.3 + side * 0.14, y, 28.32), Vector3(0.035, 0.035, 0.64),
				"metal_stained", Vector3(12 if y < 0.26 else -12, 0, 0))


func _clock_and_monitor() -> void:
	var face := Vector3(-14, 3.1, 27.93)
	_drum(face, 0.55, 0.15, "gunmetal", Vector3(90, 0, 0))
	_drum(face + Vector3(0, 0, -0.08), 0.49, 0.02, "dial", Vector3(90, 0, 0))
	for i in 12:
		var angle := i * TAU / 12.0
		var tick := Vector3(0, 0.419, -0.1).rotated(Vector3.BACK, angle)
		_box(face + tick, Vector3(0.026, 0.08, 0.015), "gunmetal", Vector3(0, 0, i * 30))
	_box(face + Vector3(0.09, 0.08, -0.11), Vector3(0.043, 0.27, 0.02), "rubber", Vector3(0, 0, -48))
	_box(face + Vector3(-0.16, 0.085, -0.12), Vector3(0.025, 0.38, 0.02), "rubber", Vector3(0, 0, 62))
	var crt := Vector3(14, 2.6, 27.64)
	_box(crt, Vector3(1.41, 1.06, 0.75), "metal_painted")
	_box(crt + Vector3(-0.09, 0, -0.38), Vector3(1.12, 0.9, 0.09), "rubber")
	_box(crt + Vector3(-0.09, 0, -0.43), Vector3(1.01, 0.78, 0.06), "phosphor")
	_label(crt + Vector3(-0.09, 0, -0.47), "SCORE\n  084\nHITS  09", 0.0038, STEEL)
	for y in [0.18, -0.02]:
		_drum(crt + Vector3(0.58, y, -0.4), 0.067, 0.06, "gunmetal", Vector3(90, 0, 0))
	for i in 5:
		_box(crt + Vector3(0.58, -0.17 - i * 0.041, -0.38), Vector3(0.14, 0.02, 0.02), "rubber")


static func self_test() -> bool:
	var root := Node3D.new()
	var room = new()
	root.add_child(room)
	room._ready()
	var ok: bool = room._lights == BAY_COUNT and room._props > 0
	var found_brass := false
	for child in room.get_children():
		if child is StaticBody3D:
			var collider := child.get_child(0) as CollisionShape3D
			var shape := collider.shape as BoxShape3D
			var bounds := AABB(child.position - shape.size * 0.5, shape.size)
			ok = ok and not bounds.intersects(LANE)
		if child is GeometryInstance3D:
			ok = ok and child.has_meta("surface")
		if child is MultiMeshInstance3D:
			found_brass = child.multimesh.instance_count == BRASS_COUNT
	root.free()
	return ok and found_brass
