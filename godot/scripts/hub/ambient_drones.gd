extends Node3D
## Visual hub traffic. All paths and scan targets are in hub coordinates.

const STEEL := Color(0.16, 0.16, 0.17)
const OLIVE := Color(0.30, 0.31, 0.27)
const AMBER := Color(1.0, 0.72, 0.35)
const WOOD := Color(0.30, 0.23, 0.16)
const PATROL_SEED := 8041
const RECON_COUNT := 3
const LEG_SECONDS := 22.0
const HOVER_SECONDS := 4.0
const EASE_TIME := 0.15
const BOB_HEIGHT := 0.08
const BOB_HZ := 0.5
const ROTOR_SPEED := 40.0
const SCAN_SPEED := 0.85
const SCAN_RADIUS := 2.2
const BANK_GAIN := 0.045
const MAX_BANK := 0.28
const SAMPLE_TIME := 0.15
const SEARCH_ANGLE := 25.0
const SEARCH_RANGE := 12.0
const SEARCH_ENERGY := 3.0
const CARGO_SECONDS := 40.0
const SWAY_SPEED := 1.8
const SWAY_ANGLE := 0.075
const ROVER_SPEED := 0.4
const TURN_SECONDS := 2.0
const BRUSH_SPEED := 5.0
const FAN_SPEED := 2.0
const BLADE_LENGTH := 1.2
const BEACON_SPEED := 2.4
const BEACON_RANGE := 6.0
const BEACON_ENERGY := 1.5
const PUFF_MIN := 8.0
const PUFF_MAX := 14.0
const PUFF_LIFE := 1.6
const STEAM_SPEED := 1.6
const MIX_RATE := 22050.0
const HUM_HZ := 180.0
const WOBBLE_HZ := 0.7
const WOBBLE_DEPTH := 0.012
const HUM_DB := -22.0
const HUM_DISTANCE := 25.0
const HUM_UNIT := 4.0
const CHUNK := 512

# Every third knot is a scan stop. Intermediate altitudes vary by patrol.
const PATROL := [
	Vector3(40, 6.4, 13), Vector3(30, 6, 24), Vector3(15, 6, 28),
	Vector3(0, 5.7, 29), Vector3(-19, 6, 25), Vector3(-35, 6, 5),
	Vector3(-40, 5.8, -16), Vector3(-12, 6, -30), Vector3(22, 6, -12),
]
const FREIGHT := [
	Vector3(30, 5, 40), Vector3(42, 5, 34), Vector3(46, 5, 23),
	Vector3(40, 5, 13), Vector3(31, 5, 18), Vector3(25, 5, 31),
]
const PERIMETER := [
	Vector3(59, 0, 59), Vector3(-59, 0, 59),
	Vector3(-59, 0, -59), Vector3(59, 0, -59),
]

class Patrol:
	var body: Node3D
	var gimbal: Node3D
	var cone: MeshInstance3D
	var path: Array[Vector3] = []

class Hum:
	var player: AudioStreamPlayer3D
	var phase := 0.0
	var wobble := 0.0

var _rng := RandomNumberGenerator.new()
var _materials := {}
var _rotors: Array[Node3D] = []
var _patrols: Array[Patrol] = []
var _hums: Array[Hum] = []
var _cargo: Node3D
var _sling: Node3D
var _rover: Node3D
var _brush: Node3D
var _fan: Node3D
var _beacon: Node3D
var _vents: Array[CPUParticles3D] = []
var _next_puff: Array[float] = []
var _time := 0.0


func _ready() -> void:
	_rng.seed = PATROL_SEED
	for i in RECON_COUNT:
		_build_drone("recon")
	_cargo = _build_drone("cargo")
	_rover = _build_drone("janitor")
	_build_fan()
	_build_vent(Vector3(-30, 0.2, -20))
	_build_vent(Vector3(30, 0.2, 22))
	_build_beacon()
	_process(0.0)
	print("AMBIENT_DRONES drones=%d machines=%d" % [_patrols.size() + 2, _vents.size() + 2])


func _pivot(parent: Node3D, label: String, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.name = label
	node.position = pos
	parent.add_child(node, true)
	return node


func _material(color: Color) -> StandardMaterial3D:
	if _materials.has(color):
		return _materials[color]
	var mat := StandardMaterial3D.new()
	mat.uv1_triplanar = true
	mat.albedo_color = color
	mat.roughness = 0.72
	if color == AMBER:
		mat.emission_enabled = true
		mat.emission = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.emission_enabled = true
		mat.emission = Color(color.r, color.g, color.b)
	_materials[color] = mat
	return mat


func _mesh(parent: Node3D, shape: PrimitiveMesh, pos: Vector3, color: Color, surface: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.position = pos
	node.material_override = _material(color)
	node.set_meta("surface", surface)
	if color.a < 1.0:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color = STEEL, surface: String = "gunmetal") -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return _mesh(parent, shape, pos, color, surface)


func _cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color = STEEL) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = 24
	shape.rings = 0
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = height
	var surface := "glass_dirty" if color == AMBER or color.a < 1.0 else "gunmetal"
	return _mesh(parent, shape, pos, color, surface)


func _build_drone(kind: String) -> Node3D:
	var body := _pivot(self, kind.to_pascal_case(), Vector3.ZERO)
	body.add_to_group("ambient_drone")
	if kind == "janitor":
		_build_rover(body)
		return body

	# Crossed panels and four round corners form the flight housing.
	var cargo := kind == "cargo"
	var hull := _pivot(body, "Hull", Vector3.ZERO)
	if cargo:
		hull.scale = Vector3.ONE * 1.65
	_box(hull, Vector3.ZERO, Vector3(0.5, 0.14, 0.28))
	_box(hull, Vector3.ZERO, Vector3(0.38, 0.139, 0.4))
	for x in [-0.19, 0.19]:
		for z in [-0.14, 0.14]:
			_cylinder(hull, Vector3(x, 0, z), 0.06, 0.138)
	_box(hull, Vector3(0, 0.078, 0), Vector3(0.32, 0.02, 0.32), OLIVE, "metal_painted")
	_box(hull, Vector3(0, -0.025, 0.202), Vector3(0.09, 0.032, 0.012), AMBER, "glass_dirty")
	var count := 6 if cargo else 4
	for i in count:
		_build_rotor(hull, TAU * (i + 0.5) / count)
	if cargo:
		_build_sling(body)
	else:
		_build_camera(body)
	if DisplayServer.get_name() != "headless" and is_inside_tree():
		_build_hum(body)
	return body


func _build_rotor(hull: Node3D, angle: float) -> void:
	var arm := _pivot(hull, "Arm", Vector3.ZERO)
	arm.rotation.y = angle
	_box(arm, Vector3(0, 0, -0.29), Vector3(0.058, 0.05, 0.47))
	var duct := TorusMesh.new()
	duct.outer_radius = 0.205
	duct.inner_radius = 0.167
	duct.rings = 32
	duct.ring_segments = 8
	var hub := Vector3(0, 0.048, -0.49)
	_mesh(arm, duct, hub, STEEL, "metal_stained").scale.y = 1.7
	_cylinder(arm, hub, 0.036, 0.09, OLIVE)
	var rotor := _pivot(arm, "Rotor", hub)
	_cylinder(rotor, Vector3.ZERO, 0.165, 0.003, Color(0.38, 0.38, 0.38, 0.12))
	_box(rotor, Vector3.ZERO, Vector3(0.32, 0.009, 0.024), OLIVE)
	_rotors.append(rotor)


func _spot(parent: Node3D, color: Color, energy: float, reach: float, angle: float) -> SpotLight3D:
	var light := SpotLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.spot_range = reach
	light.spot_angle = angle
	light.shadow_enabled = false
	parent.add_child(light)
	return light


func _build_camera(body: Node3D) -> void:
	var patrol := Patrol.new()
	patrol.body = body
	patrol.path.assign(PATROL)
	for i in patrol.path.size():
		if i % 3 != 0:
			patrol.path[i].y = _rng.randf_range(5.0, 6.6)
	_patrols.append(patrol)
	patrol.gimbal = _pivot(body, "Gimbal", Vector3(0, -0.13, -0.15))
	var ball := SphereMesh.new()
	ball.radius = 0.088
	ball.height = 0.176
	_mesh(patrol.gimbal, ball, Vector3.ZERO, STEEL, "gunmetal")
	var lens := _cylinder(patrol.gimbal, Vector3(0, 0, -0.085), 0.048, 0.025, AMBER)
	lens.rotation.x = PI / 2.0
	_spot(patrol.gimbal, Color(0.9, 0.9, 0.9), SEARCH_ENERGY, SEARCH_RANGE, SEARCH_ANGLE)
	# A unit cone points down local -Z and scales to the floor intersection.
	var cone := CylinderMesh.new()
	cone.height = 1.0
	cone.top_radius = 0.0
	cone.bottom_radius = tan(deg_to_rad(SEARCH_ANGLE))
	cone.cap_bottom = false
	patrol.cone = _mesh(patrol.gimbal, cone, Vector3.ZERO, Color(0.9, 0.9, 0.9, 0.04), "glass_dirty")
	patrol.cone.rotation.x = PI / 2.0


func _build_sling(body: Node3D) -> void:
	_sling = _pivot(body, "Sling", Vector3(0, -0.1, 0))
	_box(_sling, Vector3(0, -1, 0), Vector3(0.94, 0.68, 0.76), WOOD, "wood_pallet")
	for side in [-1.0, 1.0]:
		var x: float = side * 0.31
		_box(_sling, Vector3(x, -0.33, 0), Vector3(0.024, 0.68, 0.024))
		_box(_sling, Vector3(x, -1, 0), Vector3(0.065, 0.71, 0.79))
		_box(_sling, Vector3(0, -1, side * 0.39), Vector3(0.77, 0.07, 0.02), OLIVE).rotation.z = 0.69


func _build_rover(body: Node3D) -> void:
	_box(body, Vector3(0, 0.22, 0), Vector3(0.5, 0.29, 0.74), OLIVE, "metal_painted")
	_box(body, Vector3(0, 0.38, 0), Vector3(0.39, 0.04, 0.55))
	_box(body, Vector3(0, 0.32, -0.37), Vector3(0.16, 0.035, 0.02), AMBER, "glass_dirty")
	for side in [-1.0, 1.0]:
		_box(body, Vector3(side * 0.3, 0.12, 0), Vector3(0.14, 0.23, 0.8), STEEL, "rubber")
		for z in [-0.26, 0, 0.26]:
			_cylinder(body, Vector3(side * 0.37, 0.12, z), 0.09, 0.02, OLIVE).rotation.z = PI / 2.0
	_box(body, Vector3(0, 0.14, -0.4), Vector3(0.1, 0.07, 0.32))
	_brush = _pivot(body, "Brush", Vector3(0, 0.06, -0.52))
	_cylinder(_brush, Vector3(0, 0.04, 0), 0.2, 0.06)
	for i in 8:
		_box(_brush, Vector3.ZERO, Vector3(0.48, 0.11, 0.036), OLIVE, "rubber").rotation.y = PI * i / 8.0


func _build_fan() -> void:
	_fan = _pivot(self, "CeilingFan", Vector3(0, 8, 14))
	_cylinder(_fan, Vector3.ZERO, 0.21, 0.38)
	_cylinder(_fan, Vector3(0, -0.2, 0), 0.14, 0.05, OLIVE)
	for i in 5:
		var mount := _pivot(_fan, "Blade", Vector3.ZERO)
		mount.rotation.y = TAU * i / 5.0
		var offset := Vector3(0.14 + BLADE_LENGTH * 0.5, -0.12, 0)
		_box(mount, offset, Vector3(BLADE_LENGTH, 0.04, 0.23), OLIVE, "metal_stained").rotation.x = 0.22


func _build_vent(pos: Vector3) -> void:
	var vent := _pivot(self, "Vent", pos)
	_cylinder(vent, Vector3(0, -0.1, 0), 0.42, 0.2)
	for i in range(-3, 4):
		_box(vent, Vector3(i * 0.085, 0.01, 0), Vector3(0.045, 0.03, 0.62), OLIVE, "grate")
	var steam := CPUParticles3D.new()
	steam.emitting = false
	steam.one_shot = true
	steam.amount = 28
	steam.lifetime = PUFF_LIFE
	steam.explosiveness = 0.82
	steam.direction = Vector3.UP
	steam.gravity = Vector3.ZERO
	steam.spread = 19.0
	steam.initial_velocity_min = STEAM_SPEED * 0.6
	steam.initial_velocity_max = STEAM_SPEED
	steam.scale_amount_min = 0.5
	steam.scale_amount_max = 1.4
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	steam.color_ramp = fade
	var puff := SphereMesh.new()
	puff.radius = 0.22
	puff.height = 0.44
	puff.radial_segments = 8
	puff.rings = 4
	var mist := _material(Color(0.76, 0.76, 0.73, 0.09))
	mist.vertex_color_use_as_albedo = true
	puff.material = mist
	steam.mesh = puff
	steam.set_meta("surface", "glass_dirty")
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vent.add_child(steam)
	_vents.append(steam)
	_next_puff.append(_rng.randf_range(PUFF_MIN, PUFF_MAX))


func _build_beacon() -> void:
	_beacon = _pivot(self, "ArmoryBeacon", Vector3(33.5, 4, -30.6))
	_cylinder(_beacon, Vector3(0, -0.13, 0), 0.19, 0.08)
	_cylinder(_beacon, Vector3.ZERO, 0.125, 0.21, AMBER)
	_box(_beacon, Vector3(0, 0, 0.08), Vector3(0.29, 0.23, 0.16))
	var light := _spot(_beacon, AMBER, BEACON_ENERGY, BEACON_RANGE, 32.0)
	light.rotation.x = -0.65


func _build_hum(body: Node3D) -> void:
	var hum := Hum.new()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = MIX_RATE
	hum.player = AudioStreamPlayer3D.new()
	hum.player.stream = stream
	hum.player.volume_db = HUM_DB
	hum.player.max_distance = HUM_DISTANCE
	hum.player.unit_size = HUM_UNIT
	hum.wobble = _hums.size() * PI / 2.0
	body.add_child(hum.player)
	hum.player.play()
	_hums.append(hum)


func _fill_hum(hum: Hum) -> void:
	if not hum.player.playing:
		return
	var playback := hum.player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	var available := playback.get_frames_available()
	while available > 0:
		var frames := mini(CHUNK, available)
		var buffer := PackedVector2Array()
		buffer.resize(frames)
		for i in frames:
			var sample := 0.65 * sin(hum.phase) + 0.28 * sin(2.0 * hum.phase)
			buffer[i] = Vector2(sample, sample)
			hum.phase += TAU * HUM_HZ / MIX_RATE * (1.0 + WOBBLE_DEPTH * sin(hum.wobble))
			hum.wobble += TAU * WOBBLE_HZ / MIX_RATE
		if not playback.push_buffer(buffer):
			break
		available -= frames


func _loop(path: Array, progress: float) -> Vector3:
	var i := floori(progress)
	var n := path.size()
	var start: Vector3 = path[i % n]
	return start.cubic_interpolate(path[(i + 1) % n], path[(i + n - 1) % n], path[(i + 2) % n], progress - i)


func _flight(path: Array[Vector3], clock: float) -> Vector3:
	var leg := floori(clock / LEG_SECONDS)
	var elapsed := fposmod(clock, LEG_SECONDS) - HOVER_SECONDS
	var t := maxf(0.0, elapsed / (LEG_SECONDS - HOVER_SECONDS))
	# Integrate a trapezoidal speed profile to brake smoothly at each stop.
	var distance := t - EASE_TIME * 0.5
	if t < EASE_TIME:
		distance = t * t / (2.0 * EASE_TIME)
	elif t > 1.0 - EASE_TIME:
		distance = 1.0 - EASE_TIME - (1.0 - t) * (1.0 - t) / (2.0 * EASE_TIME)
	return _loop(path, 3.0 * (leg + distance / (1.0 - EASE_TIME)))


func _update_recon(patrol: Patrol, index: int) -> void:
	var clock := _time + index * LEG_SECONDS
	var body := patrol.body
	var pos := _flight(patrol.path, clock)
	var before := _flight(patrol.path, clock - SAMPLE_TIME)
	var after := _flight(patrol.path, clock + SAMPLE_TIME)
	var acceleration := (after - 2.0 * pos + before) / (SAMPLE_TIME * SAMPLE_TIME)
	var heading := (after - before).slide(Vector3.UP)
	if heading.length_squared() < 0.000001:
		var knot := floori(clock / LEG_SECONDS) * 3 % patrol.path.size()
		heading = (patrol.path[knot + 1] - patrol.path[knot - 1]).slide(Vector3.UP)
	var yaw := Basis.looking_at(heading, Vector3.UP)
	var local := yaw.inverse() * acceleration
	var pitch := clampf(local.z * BANK_GAIN, -MAX_BANK, MAX_BANK)
	var roll := clampf(-local.x * BANK_GAIN, -MAX_BANK, MAX_BANK)
	body.basis = yaw * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, roll)
	body.position = pos + Vector3.UP * BOB_HEIGHT * sin(TAU * BOB_HZ * _time + index)
	var sweep := _time * SCAN_SPEED + index
	var target := pos.slide(Vector3.UP) + Vector3(sin(sweep), 0, cos(sweep * 0.7)) * SCAN_RADIUS
	var aim := body.transform.affine_inverse() * target - patrol.gimbal.position
	patrol.gimbal.basis = Basis.looking_at(aim, Vector3.FORWARD)
	var reach := minf(aim.length(), SEARCH_RANGE)
	patrol.cone.scale = Vector3.ONE * reach
	patrol.cone.position.z = -0.5 * reach


func _update_rover() -> void:
	var travel := PERIMETER[0].distance_to(PERIMETER[1]) / ROVER_SPEED
	var side := travel + TURN_SECONDS
	var clock := fposmod(_time, side * PERIMETER.size())
	var i := floori(clock / side)
	var elapsed := clock - i * side
	var start: Vector3 = PERIMETER[i]
	var finish: Vector3 = PERIMETER[(i + 1) % PERIMETER.size()]
	_rover.position = start.move_toward(finish, ROVER_SPEED * elapsed)
	var turn := smoothstep(travel, side, elapsed)
	_rover.rotation.y = (1.0 - i - turn) * PI / 2.0
	_brush.rotation.y = _time * BRUSH_SPEED


func _process(delta: float) -> void:
	_time += delta
	for i in _rotors.size():
		_rotors[i].rotation.y = _time * ROTOR_SPEED * (1 if i % 2 == 0 else -1)
	for i in _patrols.size():
		_update_recon(_patrols[i], i)
	var progress := _time * FREIGHT.size() / CARGO_SECONDS
	_cargo.position = _loop(FREIGHT, progress)
	_cargo.basis = Basis.looking_at(_loop(FREIGHT, progress + 0.01) - _cargo.position)
	_sling.rotation.z = SWAY_ANGLE * sin(_time * SWAY_SPEED)
	_update_rover()
	_fan.rotation.y = _time * FAN_SPEED
	_beacon.rotation.y = _time * BEACON_SPEED
	for i in _vents.size():
		if _time >= _next_puff[i] and _vents[i].is_inside_tree():
			_vents[i].restart()
			_next_puff[i] = _time + _rng.randf_range(PUFF_MIN, PUFF_MAX)
	for hum in _hums:
		_fill_hum(hum)


static func self_test() -> bool:
	var root := Node3D.new()
	var part = load("res://scripts/hub/ambient_drones.gd").new()
	root.add_child(part)
	part._ready()
	var ok: bool = part._patrols.size() == RECON_COUNT and part._rotors.size() == 18
	ok = ok and part._vents.size() == 2 and part._rover.is_in_group("ambient_drone")
	var yard: Vector3 = part._cargo.position
	part._process(HOVER_SECONDS)
	for i in RECON_COUNT:
		var pos: Vector3 = part._patrols[i].body.position
		ok = ok and pos.distance_to(PATROL[i * 3]) <= BOB_HEIGHT + 0.001
	part._process(CARGO_SECONDS - HOVER_SECONDS)
	ok = ok and part._cargo.position.is_equal_approx(yard)
	root.free()
	return ok
