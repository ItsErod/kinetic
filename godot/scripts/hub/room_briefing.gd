extends Node3D
## West briefing room. The hub provides the ground floor at y = 0.

const WALL_H := 5.0
const CENTER := Vector3(-49, 0, -16)
const SCREEN := Vector3(-57.6, 2.55, -16)
const SCREEN_SIZE := Vector2(6.0, 3.4)
const LENS := Vector3(-47, 4.15, -16)
const ROWS := 4
const COLUMNS := 5
const FRONT_X := -52.0
const ROW_PITCH := 2.0
const SEAT_PITCH := 1.35
const RISE := 0.15
const SEAT_HEIGHT := 0.47
const SEATED := [1, 3, 7, 10, 13, 16]
const SLATS := 14
const SLAT_PITCH := 0.15
const STRIP_X := [-54.8, -50.0, -43.7]
const STRIP_ENERGY := 1.6
const STRIP_RANGE := 10.0
const BEAM_ENERGY := 6.0
const BEAM_ANGLE := 18.0
const FOG_ENERGY := 2.0
const BEAM_ALPHA := 0.04
const DUST_COUNT := 60
const DUST_LIFE := 9.0
const DUST_SPEED := 0.035
const MAP_SIZE := Vector2i(600, 340)
const GRID := 20
const MARKER_SIZE := 8
const STEEL := Color(0.16, 0.16, 0.17)
const OLIVE := Color(0.30, 0.31, 0.27)
const PAPER := Color(0.8, 0.78, 0.72)
const AMBER := Color(0.85, 0.78, 0.63)
const WHITE := Color(0.9, 0.9, 0.9)
const RED := Color(0.69, 0.16, 0.16)
const BLUE := Color(0.18, 0.44, 0.82)

var _materials: Dictionary[String, StandardMaterial3D] = {}
var _boxes: Dictionary[Vector3, BoxMesh] = {}
var _chairs := 0
var _lights := 0


func _ready() -> void:
	_palette()
	_shell()
	_windows()
	_fluorescents()
	_seating()
	_lectern()
	_screen()
	_projector()
	_boards()
	_clock()
	_coffee_table()
	_storage()
	print("ROOM_BRIEFING chairs=%d lights=%d" % [_chairs, _lights])


## Tints the thin wall stripe to the local team ("red" or "blue"), like room_team_locker.gd.
func set_team(team: String) -> void:
	var tint := BLUE if team.to_lower() == "blue" else RED
	if _materials.has("stripe"):
		_materials["stripe"].albedo_color = tint


func _palette() -> void:
	_finish("concrete_wall", Color(0.37, 0.37, 0.36))
	_finish("concrete_floor", Color(0.32, 0.32, 0.31))
	_finish("gunmetal", STEEL, 0.6)
	_finish("metal_painted", OLIVE, 0.3)
	_finish("metal_stained", Color(0.4, 0.4, 0.38), 0.65)
	_finish("wood_pallet", Color(0.30, 0.23, 0.16))
	_finish("fabric_tech", Color(0.18, 0.19, 0.17))
	_finish("paper", PAPER)
	_finish("stripe", RED)
	_finish("glass_dirty", Color(0.4, 0.39, 0.36), 0.0, 0.5) 
	_finish("daylight", PAPER, 0.0, 1.65)
	_finish("tube", AMBER, 0.0, 2.4)
	_finish("lens", WHITE, 0.0, 3.0)
	_finish("dust", PAPER, 0.0, 0.85)
	_finish("shaft", Color(0.9, 0.9, 0.9, BEAM_ALPHA), 0.0, 0.55)
	_materials["shaft"].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_materials["shaft"].cull_mode = BaseMaterial3D.CULL_DISABLED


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


func _mesh(geometry: Mesh, pos: Vector3, surface: String, parent: Node3D = self) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = geometry
	item.material_override = _materials[surface]
	item.position = pos
	item.set_meta("surface", surface)
	parent.add_child(item)
	return item


func _box(pos: Vector3, size: Vector3, surface: String, parent: Node3D = self) -> MeshInstance3D:
	if not _boxes.has(size):
		var box := BoxMesh.new()
		box.size = size
		_boxes[size] = box
	return _mesh(_boxes[size], pos, surface, parent)


func _cylinder(pos: Vector3, radius: float, height: float, surface: String) -> MeshInstance3D:
	var drum := CylinderMesh.new()
	drum.top_radius = radius
	drum.bottom_radius = radius
	drum.height = height
	drum.radial_segments = 24
	return _mesh(drum, pos, surface)


func _quad(pos: Vector3, size: Vector2, surface: String, yaw: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var item := _mesh(quad, pos, surface)
	item.rotation_degrees.y = yaw
	return item


func _collision(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)


func _wall(pos: Vector3, size: Vector3) -> void:
	_box(pos, size, "concrete_wall")
	_collision(pos, size)


func _shell() -> void:
	var mid := WALL_H * 0.5
	_wall(Vector3(-57.9, mid, -16), Vector3(0.2, WALL_H, 20))
	_wall(Vector3(-49, mid, -6.1), Vector3(17.6, WALL_H, 0.2))
	# East entrance spans z = -18 to -15, with a three metre lintel clearance.
	_wall(Vector3(-40.1, mid, -22), Vector3(0.2, WALL_H, 8))
	_wall(Vector3(-40.1, mid, -10.5), Vector3(0.2, WALL_H, 9))
	_wall(Vector3(-40.1, 4, -16.5), Vector3(0.2, 2, 3))
	for z in [-18.06, -14.94]:
		_box(Vector3(-40.16, 1.5, z), Vector3(0.32, 3, 0.12), "gunmetal")
	_box(Vector3(-40.16, 3.08, -16.5), Vector3(0.32, 0.16, 3.24), "gunmetal")
	_box(CENTER + Vector3.UP * (WALL_H + 0.1), Vector3(18, 0.2, 20), "concrete_floor")
	_box(Vector3(-49, 1, -6.215), Vector3(17.6, 0.07, 0.03), "stripe")
	_box(Vector3(-49, 0.1, -6.24), Vector3(17.6, 0.2, 0.08), "gunmetal")
	# Paired conduits, with clamps at each concrete joint.
	for y in [4.3, 4.43]:
		_cylinder(Vector3(-49, y, -6.31), 0.04, 17.6, "gunmetal").rotation.z = PI / 2
	for i in 8:
		var x := -56.7 + i * 2.2
		_box(Vector3(x, 4.37, -6.32), Vector3(0.06, 0.29, 0.16), "metal_stained")
		_box(Vector3(x, 2.56, -6.205), Vector3(0.018, 4.8, 0.01), "concrete_floor")


func _windows() -> void:
	_wall(Vector3(-49, 0.75, -25.9), Vector3(17.6, 1.5, 0.2))
	_wall(Vector3(-49, 4.3, -25.9), Vector3(17.6, 1.4, 0.2))
	for i in 4:
		_wall(Vector3(-56.8 + i * 5.2, 2.55, -25.9), Vector3(2, 2.1, 0.2))
	for i in 3:
		var x := -54.2 + i * 5.2
		_collision(Vector3(x, 2.55, -25.9), Vector3(3.2, 2.1, 0.12))
		_box(Vector3(x, 2.55, -25.94), Vector3(3.2, 2.1, 0.05), "glass_dirty")
		_box(Vector3(x, 1.46, -25.75), Vector3(3.45, 0.08, 0.42), "metal_stained")
		_box(Vector3(x, 3.64, -25.79), Vector3(3.3, 0.1, 0.22), "gunmetal")
		for offset in [-1.55, 0, 1.55]:
			_box(Vector3(x + offset, 2.55, -25.87), Vector3(0.07, 2.1, 0.06), "gunmetal")
		for j in SLATS:
			var y := 1.5 + (j + 0.5) * SLAT_PITCH
			var slat := _box(Vector3(x, y, -25.74), Vector3(3.18, 0.025, 0.16), "metal_painted")
			slat.rotation_degrees = Vector3(31 + 6 * sin(j), 0, 0.48 * sin(j + i))
			_quad(Vector3(x, y - 0.065, -25.82), Vector2(3.14, 0.025), "daylight", 0)


func _fluorescents() -> void:
	for x in STRIP_X:
		var pos := Vector3(x, 4.86, -16)
		_box(pos, Vector3(0.42, 0.17, 6.4), "gunmetal")
		for side in [-1, 1]:
			var tube := _cylinder(pos + Vector3(side * 0.095, -0.1, 0), 0.047, 6.18, "tube")
			tube.rotation.x = PI / 2
		var light := OmniLight3D.new()
		light.light_color = AMBER
		light.light_energy = STRIP_ENERGY
		light.omni_range = STRIP_RANGE
		light.shadow_enabled = false
		light.position = pos + Vector3.DOWN * 0.32
		add_child(light)
		_lights += 1


func _seating() -> void:
	var slot := 0
	for row in ROWS:
		var x := FRONT_X + row * ROW_PITCH
		var height := row * RISE
		if row > 0:
			var step := Vector3(x, height * 0.5, CENTER.z)
			var size := Vector3(ROW_PITCH, height, 9.6)
			_box(step, size, "concrete_floor")
			_collision(step, size)
			_box(Vector3(x - ROW_PITCH * 0.5 + 0.05, height, CENTER.z),
				Vector3(0.1, 0.012, 9.6), "metal_stained")
		_collision(Vector3(x + 0.055, height + 0.49, CENTER.z),
			Vector3(0.78, 0.98, (COLUMNS - 1) * SEAT_PITCH + 0.62))
		for col in COLUMNS:
			var chair := Node3D.new()
			chair.name = "Chair_%02d" % (_chairs + 1)
			chair.position = Vector3(x, height, CENTER.z + (col - 2) * SEAT_PITCH)
			if _chairs in [4, 6, 12, 19]:
				chair.position.x += 0.13
				chair.rotation_degrees.y = -8 if col == 4 else 6
			add_child(chair)
			_chair(chair)
			if _chairs in SEATED:
				slot += 1
				_slot("NpcSlot_Seat_%d" % slot, chair.position + Vector3.UP * SEAT_HEIGHT,
					"sit", PI / 2 + chair.rotation.y)
			_chairs += 1


func _chair(chair: Node3D) -> void:
	_box(Vector3(0, 0.42, 0), Vector3(0.54, 0.1, 0.56), "fabric_tech", chair)
	var back := _box(Vector3(0.26, 0.77, 0), Vector3(0.095, 0.45, 0.56), "fabric_tech", chair)
	back.rotation_degrees.z = -7
	for side in [-1, 1]:
		var z: float = side * 0.235
		_box(Vector3(-0.21, 0.2, z), Vector3(0.035, 0.4, 0.035), "metal_stained", chair)
		_box(Vector3(0.21, 0.34, z), Vector3(0.035, 0.68, 0.035), "metal_stained", chair)
		_box(Vector3(0, 0.36, z), Vector3(0.46, 0.035, 0.035), "gunmetal", chair)


func _slot(id: String, pos: Vector3, pose: String, yaw: float) -> void:
	var marker := Marker3D.new()
	marker.name = id
	marker.position = pos
	marker.rotation.y = yaw
	marker.add_to_group("npc_slot")
	marker.set_meta("pose", pose)
	add_child(marker)


func _lectern() -> void:
	var base := Vector3(-55, 0, -12.45)
	_box(base + Vector3.UP * 0.06, Vector3(0.82, 0.12, 1.04), "gunmetal")
	_box(base + Vector3.UP * 0.6, Vector3(0.52, 1.04, 0.88), "wood_pallet")
	_box(base + Vector3(0.265, 0.64, 0), Vector3(0.025, 0.76, 0.68), "metal_painted")
	var top := _box(base + Vector3.UP * 1.14, Vector3(0.8, 0.09, 1.1), "wood_pallet")
	top.rotation_degrees.z = 9
	_box(base + Vector3.UP * 1.195, Vector3(0.32, 0.01, 0.23), "paper").rotation.z = top.rotation.z
	_slot("NpcSlot_Presenter", base + Vector3.LEFT * 0.8, "stand", -PI / 2)


func _screen() -> void:
	_box(SCREEN + Vector3.LEFT * 0.075, Vector3(0.12, 3.56, 6.16), "gunmetal")
	for dy in [-1.77, 1.77]:
		_cylinder(SCREEN + Vector3.UP * dy, 0.055, 6.28, "metal_stained").rotation.x = PI / 2
	_finish("projection", WHITE, 0.0, 0.65)
	var mat := _materials["projection"]
	# Keep the entire plan in one UV rectangle on the east-facing canvas.
	mat.uv1_triplanar = false
	mat.albedo_texture = _map_texture()
	mat.emission_texture = mat.albedo_texture
	_quad(SCREEN, SCREEN_SIZE, "projection", 90)


func _map_texture() -> ImageTexture:
	var plan := Image.create(MAP_SIZE.x, MAP_SIZE.y, false, Image.FORMAT_RGB8)
	plan.fill(Color(0.84, 0.84, 0.81))
	var grid_ink := Color(0.39, 0.39, 0.38)
	for x in range(0, MAP_SIZE.x, GRID):
		plan.fill_rect(Rect2i(x, 0, 1, MAP_SIZE.y), grid_ink)
	for y in range(0, MAP_SIZE.y, GRID):
		plan.fill_rect(Rect2i(0, y, MAP_SIZE.x, 1), grid_ink)
	# Two wings around a central lane. Knock doorways out of the heavy outlines.
	var fill := Color(0.69, 0.69, 0.65)
	for room in [
		Rect2i(40, 140, 520, 60), Rect2i(60, 60, 100, 84),
		Rect2i(156, 40, 124, 104), Rect2i(340, 60, 80, 84),
		Rect2i(416, 40, 124, 104), Rect2i(60, 196, 160, 84),
		Rect2i(260, 196, 100, 104), Rect2i(356, 196, 104, 64),
		Rect2i(456, 196, 84, 104)
	]:
		plan.fill_rect(room, STEEL)
		plan.fill_rect(room.grow(-4), fill)
	for x in [100, 240, 380, 480]:
		plan.fill_rect(Rect2i(x, 140, 16, 4), fill)
	for x in [180, 280, 400, 500]:
		plan.fill_rect(Rect2i(x, 196, 16, 4), fill)
	for x in range(64, 540, GRID):
		plan.fill_rect(Rect2i(x, 169, 11, 2), grid_ink)
	for x in [80, 120, 440, 480]:
		plan.fill_rect(Rect2i(x, 80, 14, 32), grid_ink)
	var marker := Vector2i.ONE * MARKER_SIZE
	plan.fill_rect(Rect2i(Vector2i(104, 158), marker), RED)
	plan.fill_rect(Rect2i(Vector2i(504, 176), marker), BLUE)
	plan.generate_mipmaps()
	return ImageTexture.create_from_image(plan)


func _projector() -> void:
	var aim := Basis.looking_at(SCREEN - LENS, Vector3.UP)
	var distance := LENS.distance_to(SCREEN)
	var housing := LENS + aim.z * 0.42
	_cylinder(Vector3(housing.x, 4.68, housing.z), 0.055, 0.64, "gunmetal")
	_box(housing, Vector3(0.83, 0.31, 0.58), "metal_painted").basis = aim
	for i in 7:
		var vent := housing + aim * Vector3(-0.3 + i * 0.045, 0, 0.294)
		_box(vent, Vector3(0.021, 0.15, 0.012), "gunmetal").basis = aim
	var axial := aim.rotated(aim.x, PI / 2)
	_cylinder(LENS + aim.z * 0.07, 0.112, 0.16, "gunmetal").basis = axial
	_cylinder(LENS, 0.087, 0.025, "lens").basis = axial
	var spot := SpotLight3D.new()
	spot.transform = Transform3D(aim, LENS)
	spot.light_color = WHITE
	spot.light_energy = BEAM_ENERGY
	spot.spot_angle = BEAM_ANGLE
	spot.spot_range = distance + 2.0
	spot.light_volumetric_fog_energy = FOG_ENERGY
	spot.shadow_enabled = false
	add_child(spot)
	_lights += 1
	# Cylinder +Y points back to the lens. Flatten its far rim to the canvas aspect.
	var cone := CylinderMesh.new()
	cone.top_radius = 0.08
	cone.bottom_radius = SCREEN_SIZE.x * 0.5
	cone.height = distance
	cone.cap_top = false
	cone.cap_bottom = false
	var shaft := _mesh(cone, LENS.lerp(SCREEN, 0.5), "shaft")
	shaft.basis = axial.scaled_local(Vector3(1, 1, SCREEN_SIZE.y / SCREEN_SIZE.x))
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dust(aim, distance)


func _dust(aim: Basis, distance: float) -> void:
	var dust := CPUParticles3D.new()
	dust.transform = Transform3D(aim, LENS)
	dust.amount = DUST_COUNT
	dust.lifetime = DUST_LIFE
	dust.preprocess = DUST_LIFE
	dust.local_coords = true
	dust.gravity = Vector3.ZERO
	dust.direction = Vector3.UP
	dust.spread = 90.0
	dust.initial_velocity_min = DUST_SPEED * 0.4
	dust.initial_velocity_max = DUST_SPEED
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	var rng := RandomNumberGenerator.new()
	rng.seed = 417
	var points := PackedVector3Array()
	for i in DUST_COUNT:
		var t := rng.randf_range(0.2, 0.94)
		var offset := Vector2.RIGHT.rotated(rng.randf() * TAU) * rng.randf() * t * 0.42 * SCREEN_SIZE
		points.append(Vector3(offset.x, offset.y, -distance * t))
	dust.emission_points = points
	var mote := SphereMesh.new()
	mote.radius = 0.009
	mote.height = 0.018
	mote.radial_segments = 6
	mote.rings = 3
	mote.material = _materials["dust"]
	dust.mesh = mote
	dust.set_meta("surface", "dust")
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.emitting = DisplayServer.get_name() != "headless"
	add_child(dust)


func _boards() -> void:
	var board := Vector3(-57.69, 2.05, -21.9)
	_box(board, Vector3(0.14, 2.08, 4.2), "metal_stained")
	_box(board + Vector3.RIGHT * 0.08, Vector3(0.04, 1.93, 4.05), "paper")
	_box(board + Vector3(0.15, -1, 0), Vector3(0.21, 0.045, 4.05), "gunmetal")
	var notes := ["OBJ: HOLD LANE 3", "TEAM RED / TEAM BLUE", "NO FREE RUNNING INDOORS"]
	for i in notes.size():
		var label := Label3D.new()
		label.text = notes[i]
		label.modulate = STEEL
		label.outline_size = 0
		label.pixel_size = 0.009
		label.position = board + Vector3(0.11, 0.52 - i * 0.51, 0)
		label.rotation_degrees = Vector3(0, 90, 2 - i * 1.6)
		label.set_meta("surface", "ink")
		add_child(label)
	var cork := Vector3(-44.2, 2.05, -6.29)
	_box(cork, Vector3(3.1, 1.7, 0.14), "gunmetal")
	_box(cork + Vector3.FORWARD * 0.08, Vector3(2.96, 1.56, 0.04), "wood_pallet")
	for i in 10:
		var pos := cork + Vector3((i % 5 - 2) * 0.54, (0.32 if i < 5 else -0.32) + sin(i) * 0.04, -0.11)
		_quad(pos, Vector2(0.37, 0.5), "paper", 180).rotation.z = 0.1 * sin(i * 3.7)
		var pin := pos + Vector3(0, 0.2, -0.012)
		_cylinder(pin, 0.023, 0.025, "gunmetal").rotation.x = PI / 2


func _clock() -> void:
	var center := Vector3(-57.7, 3.48, -10.75)
	_cylinder(center, 0.49, 0.14, "gunmetal").rotation.z = PI / 2
	_cylinder(center + Vector3.RIGHT * 0.08, 0.445, 0.03, "paper").rotation.z = PI / 2
	for i in 12:
		var angle := i * TAU / 12
		var radial := Vector3.UP.rotated(Vector3.RIGHT, angle)
		_box(center + radial * 0.38 + Vector3.RIGHT * 0.1, Vector3(0.012, 0.075, 0.026), "gunmetal").rotation.x = angle
	for hand in [Vector2(0.23, 1.3), Vector2(0.34, -2.1)]:
		var offset: Vector3 = Vector3.UP.rotated(Vector3.RIGHT, hand.y) * hand.x * 0.5
		_box(center + offset + Vector3.RIGHT * 0.12, Vector3(0.02, hand.x, 0.035), "gunmetal").rotation.x = hand.y


func _coffee_table() -> void:
	var table := Vector3(-41.05, 0.84, -10.2)
	_box(table, Vector3(0.94, 0.08, 3.2), "wood_pallet")
	for x in [-0.39, 0.39]:
		for z in [-1.47, 1.47]:
			_box(table + Vector3(x, -0.44, z), Vector3(0.065, 0.8, 0.065), "gunmetal")
	var flask := table + Vector3(0, 0.04, -0.86)
	_cylinder(flask + Vector3.UP * 0.23, 0.12, 0.46, "metal_stained")
	_cylinder(flask + Vector3.UP * 0.5, 0.098, 0.08, "gunmetal")
	_box(flask + Vector3(0, 0.26, -0.145), Vector3(0.06, 0.23, 0.07), "gunmetal")
	for i in 5:
		var cup := table + Vector3(0.22 * sin(i * 2), 0.04, -0.26 + i * 0.3)
		_cylinder(cup + Vector3.UP * 0.065, 0.053, 0.13, "paper")
		_cylinder(cup + Vector3.UP * 0.13, 0.046, 0.003, "wood_pallet")


func _storage() -> void:
	var bin_pos := Vector3(-41, 0, -12.53)
	_cylinder(bin_pos + Vector3.UP * 0.37, 0.32, 0.74, "metal_painted")
	_cylinder(bin_pos + Vector3.UP * 0.74, 0.335, 0.045, "metal_stained")
	_cylinder(bin_pos + Vector3.UP * 0.765, 0.30, 0.01, "gunmetal")
	# Folded flat against the rear wall, nested with a slight lean.
	for i in 5:
		var folded := Node3D.new()
		folded.position = Vector3(-40.53 - i * 0.16, 0, -23.35)
		folded.rotation_degrees.z = -8
		add_child(folded)
		for z in [-0.27, 0.27]:
			_box(Vector3(0, 0.59, z), Vector3(0.036, 1.18, 0.036), "metal_stained", folded)
			_box(Vector3(-0.052, 0.4, z), Vector3(0.032, 0.8, 0.032), "gunmetal", folded)
		_box(Vector3(0, 1.04, 0), Vector3(0.065, 0.28, 0.54), "metal_painted", folded)
		_box(Vector3(-0.055, 0.58, 0), Vector3(0.065, 0.49, 0.54), "fabric_tech", folded)


static func self_test() -> bool:
	var root := Node3D.new()
	var room = new()
	root.add_child(room)
	room._ready()
	var ok: bool = room._chairs == ROWS * COLUMNS and room._lights == STRIP_X.size() + 1
	var slots := 0
	var doorway := AABB(Vector3(-41.2, 0, -18), Vector3(1.2, 3, 3))
	for child in room.get_children():
		if child is Marker3D:
			slots += 1
			var pose := "stand" if child.name == "NpcSlot_Presenter" else "sit"
			ok = ok and child.is_in_group("npc_slot") and child.get_meta("pose") == pose
		if child is StaticBody3D:
			var collider := child.get_child(0) as CollisionShape3D
			var shape := collider.shape as BoxShape3D
			ok = ok and not doorway.intersects(AABB(child.position - shape.size * 0.5, shape.size))
		if child is GeometryInstance3D:
			ok = ok and child.has_meta("surface")
	root.free()
	return ok and slots == SEATED.size() + 1
