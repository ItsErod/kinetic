extends Node3D

enum Kind { STRIP, WORK, WALL, TEAM }

const LIGHT_LIMIT := 96
const SHADOW_LIMIT := 12
const LAYOUT_SEED := 23761
const HALF_WIDTH := 40
const SOUTH := -50
const NORTH := 55
const GRID := 8
const WALL_STEP := 12
const WALL_HEIGHT := 3.0
const CEILING := 5.5
const WORK_INSET := 3.0
const WORK_HEIGHT := 4.5
const WORK_JITTER := 5.0
const DOOR_X := 30.0
const DOOR_HEIGHT := 3.2
const TEAM_BOUNDARY := 20.0
const WHITE := Color(1.0, 0.93, 0.82)
const WARM := Color(1.0, 0.89, 0.76)
const RED := Color(0.9, 0.15, 0.12)
const BLUE := Color(0.12, 0.3, 0.95)
const EMISSION := 4.5
const STRIP_RANGE := 14.0
const SHORT_RANGE := 8.0
const WORK_RANGE := 11.0
const WORK_ANGLE := 47.0
const STRIP_ENERGY := 2.1
const WORK_ENERGY := 2.5
const WALL_ENERGY := 1.4
const TEAM_ENERGY := 0.9
const CAGE_BARS := 8

# Share the finished meshes, including their materials, across all placements.
var _boxes: Dictionary[Vector3, BoxMesh] = {}
var _metal := StandardMaterial3D.new()
var _diffusers: Dictionary[Color, StandardMaterial3D] = {}
var _lights: Array[Light3D] = []

func _init() -> void:
	_metal.albedo_color = Color(0.12, 0.12, 0.12)
	_metal.roughness = 0.45
	_metal.metallic = 0.9
	_metal.set_meta("surface", "gunmetal")

func _ready() -> void:
	add_to_group("practical_fixtures")
	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT_SEED
	for side in [-1, 1]:
		var sign_x: int = side
		_place(Kind.TEAM, Vector3(sign_x * DOOR_X, DOOR_HEIGHT, 0))
		for z in range(SOUTH + 4, NORTH, WALL_STEP):
			_place(Kind.WALL, Vector3(sign_x * HALF_WIDTH, WALL_HEIGHT, z), -sign_x * PI / 2)
		var end_z := SOUTH if sign_x < 0 else NORTH
		for x in range(-HALF_WIDTH + 4, HALF_WIDTH, WALL_STEP):
			_place(Kind.WALL, Vector3(x, WALL_HEIGHT, end_z), 0.0 if sign_x < 0 else PI)
		for bay in [-3, -1, 1, 3]:
			var z: float = bay * WALL_STEP + rng.randf_range(-WORK_JITTER, WORK_JITTER)
			_place(Kind.WORK, Vector3(sign_x * (HALF_WIDTH - WORK_INSET), WORK_HEIGHT, z))

	# Wall lamps cover the outer grid. Alternate interior cells to fit the light cap.
	var stagger := false
	for z in range(SOUTH + GRID, NORTH - GRID, GRID):
		var start_x := -HALF_WIDTH + GRID + (GRID if stagger else 0)
		for x in range(start_x, HALF_WIDTH, GRID * 2):
			_place(Kind.STRIP, Vector3(x, CEILING, z))
		stagger = not stagger

	_lights.sort_custom(_nearer)
	var shadowed := mini(SHADOW_LIMIT, _lights.size())
	for i in range(shadowed):
		_lights[i].shadow_enabled = true
	print("PRACTICAL_FIXTURES fixtures=%d lights=%d shadowed=%d" % [
		get_child_count(), _lights.size(), shadowed])

func _nearer(a: Light3D, b: Light3D) -> bool:
	return a.get_parent_node_3d().global_position.length_squared() < b.get_parent_node_3d().global_position.length_squared()

func _place(kind: Kind, at: Vector3, yaw: float = 0.0) -> Node3D:
	if _lights.size() >= LIGHT_LIMIT:
		return null
	var body := Node3D.new()
	body.name = Kind.keys()[kind]
	body.position = at
	body.rotation.y = yaw
	body.set_meta("surface", "gunmetal")
	add_child(body, true)
	var light: Light3D
	match kind:
		Kind.STRIP:
			_box(body, Vector3(3.6, 0.14, 0.42), Vector3.ZERO)
			_box(body, Vector3(3.34, 0.08, 0.32), Vector3(0, -0.1, 0), _lens(WHITE))
			for end in [-1, 1]:
				_box(body, Vector3(0.13, 0.22, 0.44), Vector3(end * 1.72, -0.03, 0))
			light = _omni(STRIP_RANGE, STRIP_ENERGY, WHITE, Vector3(0, -0.25, 0))
		Kind.WORK:
			light = _work_lamp(body)
		Kind.WALL, Kind.TEAM:
			var team := kind == Kind.TEAM
			var tint := _team_color(at.x) if team else WARM
			var width := 0.95 if team else 0.5
			_box(body, Vector3(width, 0.38, 0.18), Vector3(0, 0, 0.09))
			_box(body, Vector3(width + 0.06, 0.06, 0.38), Vector3(0, 0.18, 0.19))
			_box(body, Vector3(width - 0.1, 0.25, 0.13), Vector3(0, -0.04, 0.23), _lens(tint))
			light = _omni(SHORT_RANGE, TEAM_ENERGY if team else WALL_ENERGY, tint, Vector3(0, -0.12, 0.42))
	light.shadow_enabled = false
	body.add_child(light)
	_lights.append(light)
	return body

static func _team_color(x: float) -> Color:
	if x < -TEAM_BOUNDARY:
		return RED
	if x > TEAM_BOUNDARY:
		return BLUE
	return WHITE

func _work_lamp(body: Node3D) -> SpotLight3D:
	var drop := CEILING - WORK_HEIGHT
	_box(body, Vector3(0.07, drop, 0.07), Vector3(0, drop / 2, 0))
	_cylinder(body, 0.3, 0.16, 0.0, _metal)
	_cylinder(body, 0.17, 0.4, -0.27, _lens(WARM))
	for i in range(CAGE_BARS):
		var offset := Vector3(0.23, -0.29, 0).rotated(Vector3.UP, TAU * i / CAGE_BARS)
		_box(body, Vector3(0.025, 0.46, 0.025), offset)
	for i in range(2):
		var bar := _box(body, Vector3(0.5, 0.025, 0.025), Vector3(0, -0.52, 0))
		bar.rotation.y = i * PI / 2
	var spot := SpotLight3D.new()
	spot.position.y = -0.58
	spot.rotation.x = -PI / 2
	spot.spot_range = WORK_RANGE
	spot.spot_angle = WORK_ANGLE
	spot.light_energy = WORK_ENERGY
	spot.light_color = WARM
	return spot

static func _omni(radius: float, energy: float, tint: Color, offset: Vector3) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.omni_range = radius
	lamp.light_energy = energy
	lamp.light_color = tint
	lamp.position = offset
	return lamp

func _lens(tint: Color) -> StandardMaterial3D:
	if not _diffusers.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.emission_enabled = true
		mat.emission = tint
		mat.emission_energy_multiplier = EMISSION
		_diffusers[tint] = mat
	return _diffusers[tint]

func _box(body: Node3D, size: Vector3, offset: Vector3, mat: StandardMaterial3D = null) -> MeshInstance3D:
	if not _boxes.has(size):
		var box := BoxMesh.new()
		box.size = size
		_boxes[size] = box
	return _mount(body, _boxes[size], offset, mat if mat != null else _metal)

func _cylinder(body: Node3D, radius: float, height: float, y: float, mat: StandardMaterial3D) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = height
	_mount(body, cylinder, Vector3(0, y, 0), mat)

func _mount(body: Node3D, mesh: Mesh, offset: Vector3, mat: StandardMaterial3D) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = offset
	piece.material_override = mat
	if mat == _metal:
		piece.set_meta("surface", "gunmetal")
	else:
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(piece)
	return piece

static func self_test() -> bool:
	var rig := new()
	var valid := true
	for kind in Kind.values():
		var body: Node3D = rig._place(kind, Vector3(-DOOR_X, DOOR_HEIGHT, 0))
		if body == null or body.find_children("*", "Light3D", true, false).size() != 1:
			valid = false
	rig.free()
	return valid
