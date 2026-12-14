extends Node3D
## Visual hub traffic. All paths and scan targets are in hub coordinates.

const STEEL := Color(0.16, 0.16, 0.17)
const OLIVE := Color(0.30, 0.31, 0.27)
const AMBER := Color(1.0, 0.72, 0.35)
const WOOD := Color(0.30, 0.23, 0.16)
const PATROL_SEED := 8041
const RECON_COUNT := 3
const Rooms = preload("res://scripts/hub/hub_rooms.gd")
const Hub = preload("res://scripts/hub/hub_builder.gd")
const ROOM_NAMES := ["Armory", "Briefing", "TeamLocker", "RangeLane"]
const AIR_LIMIT := Hub.HALF - 1.5
const CORNER := Hub.HALF - 2.0
const EDGE_LENGTH := 10.0
const OBSTACLE_HORIZON := 1.0
const AIR_LAYER := 2
const GROUND_LAYER := 1
const RECON_RADIUS := 0.6
const CARGO_RADIUS := 1.0
const RECON_HEIGHT := 6.0
const CARGO_HEIGHT := 5.0
const RECON_SPEED := 3.5
const CARGO_SPEED := 2.5
const MAX_SPEED := 4.0
const ARRIVAL := 0.2
const SCAN_INTERVAL := 3
const STOP_SECONDS := 2.0
const HOVER_SECONDS := 4.0
const TURN_RATE := 5.0
const BOB_HEIGHT := 0.08
const BOB_HZ := 0.5
const ROTOR_SPEED := 40.0
const SCAN_SPEED := 0.85
const SCAN_RADIUS := 2.2
const BANK_GAIN := 0.1
const MAX_BANK := deg_to_rad(12.0)
const SEARCH_ANGLE := 25.0
const SEARCH_RANGE := 12.0
const SEARCH_ENERGY := 3.0
const NAV_TIMEOUT := 10.0
const ROVER_RADIUS := 0.5
const PATH_DISTANCE := 0.5
const TARGET_DISTANCE := 0.6
const TEST_DELTA := 1.0 / 60.0
const TEST_SECONDS := 5.0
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

# Goals in hub XZ. The west stop clears Briefing and the return passes south of parkour.
const PATROL := [
	Vector2(40, 13), Vector2(30, 24), Vector2(15, 28),
	Vector2(0, 27), Vector2(-19, 25), Vector2(-35, 5),
	Vector2(-36, -16), Vector2(-12, 1), Vector2(12, 1),
	Vector2(33.5, -26), Vector2(39, -15), Vector2(40, -2),
]
const FREIGHT := [
	Vector2(30, 40), Vector2(42, 34), Vector2(46, 23),
	Vector2(39, 15), Vector2(31, 18), Vector2(25, 31),
]
const CORNERS := [
	Vector3(CORNER, 0, CORNER), Vector3(-CORNER, 0, CORNER),
	Vector3(-CORNER, 0, -CORNER), Vector3(CORNER, 0, -CORNER),
]

class Patrol:
	var body: Node3D
	var gimbal: Node3D
	var cone: MeshInstance3D
	var agent: NavigationAgent3D
	var goals: Array
	var goal := 0
	var height: float
	var speed: float
	var phase: float
	var hover := 0.0
	var previous_velocity := Vector3.ZERO
	var bank := 0.0

class Hum:
	var player: AudioStreamPlayer3D
	var phase := 0.0
	var wobble := 0.0

var _rng := RandomNumberGenerator.new()
var _materials := {}
var _rotors: Array[Node3D] = []
var _patrols: Array[Patrol] = []
var _hums: Array[Hum] = []
var _rover_agent: NavigationAgent3D
var _nav_wait := NAV_TIMEOUT
var _corner := 0
var _turn := 0.0
var _turn_start := 0.0
var _driving := false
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
	_build_drone("cargo")
	_rover = _build_drone("janitor")
	_rover.position = CORNERS[0]
	_rover.set_meta("nav_paused", true)
	_rover_agent = _agent(_rover, ROVER_RADIUS, ROVER_SPEED, GROUND_LAYER)
	_rover_agent.path_desired_distance = PATH_DISTANCE
	_rover_agent.target_desired_distance = TARGET_DISTANCE
	_rover_agent.velocity_computed.connect(_drive)
	for room in ROOM_NAMES:
		_outline(Rooms.KEEP_CLEAR[room], false)
	_outline(Rect2(-AIR_LIMIT, -AIR_LIMIT, AIR_LIMIT * 2, AIR_LIMIT * 2), true)
	_build_fan()
	_build_vent(Vector3(-30, 0.2, -20))
	_build_vent(Vector3(30, 0.2, 22))
	_build_beacon()
	_process(0.0)
	print("AMBIENT_DRONES drones=%d machines=%d" % [_patrols.size() + 1, _vents.size() + 2])
	print("DRONE_NAV goals=%d crossings=%d" % [PATROL.size() + FREIGHT.size(), _crossings()])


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
	var patrol := Patrol.new()
	patrol.body = body
	patrol.height = CARGO_HEIGHT if cargo else RECON_HEIGHT
	patrol.speed = CARGO_SPEED if cargo else RECON_SPEED
	patrol.goals = FREIGHT if cargo else PATROL
	patrol.phase = _patrols.size()
	var start := 0 if cargo else _patrols.size() * SCAN_INTERVAL
	var point: Vector2 = patrol.goals[start]
	body.position = Vector3(point.x, patrol.height, point.y)
	patrol.goal = start + 1
	body.basis = Basis.looking_at(_offset(patrol))
	patrol.agent = _agent(body, CARGO_RADIUS if cargo else RECON_RADIUS, MAX_SPEED, AIR_LAYER)
	patrol.agent.velocity_computed.connect(_fly.bind(patrol))
	_patrols.append(patrol)
	if cargo:
		_build_sling(body)
	else:
		_build_camera(patrol)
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


func _build_camera(patrol: Patrol) -> void:
	var body := patrol.body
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


func _agent(body: Node3D, radius: float, speed: float, layer: int) -> NavigationAgent3D:
	body.add_to_group("nav_actor")
	var agent := NavigationAgent3D.new()
	agent.radius = radius
	agent.max_speed = speed
	agent.time_horizon_obstacles = OBSTACLE_HORIZON
	agent.use_3d_avoidance = false
	agent.avoidance_layers = layer
	agent.avoidance_mask = layer
	agent.avoidance_enabled = true
	body.add_child(agent)
	return agent


func _outline(bounds: Rect2, inward: bool) -> void:
	var low := bounds.position
	var high := bounds.end
	var points := PackedVector3Array([
		Vector3(low.x, 0, low.y), Vector3(high.x, 0, low.y),
		Vector3(high.x, 0, high.y), Vector3(low.x, 0, high.y),
	])
	if inward:
		points.reverse()
	# Keep nearby vertices along long walls so avoidance also sees their midpoints.
	var edges := PackedVector3Array()
	for i in points.size():
		var steps := ceili(points[i - 1].distance_to(points[i]) / EDGE_LENGTH)
		for j in steps:
			edges.append(points[i - 1].lerp(points[i], float(j) / steps))
	var obstacle := NavigationObstacle3D.new()
	obstacle.vertices = edges
	obstacle.height = Rooms.WALL_HEIGHT
	obstacle.avoidance_layers = AIR_LAYER
	obstacle.avoidance_enabled = true
	add_child(obstacle)


static func _crossings() -> int:
	var count := 0
	for goals: Array in [PATROL, FREIGHT]:
		for i in goals.size():
			for room in ROOM_NAMES:
				var bounds: Rect2 = Rooms.KEEP_CLEAR[room]
				var box := AABB(Vector3(bounds.position.x, 0, bounds.position.y),
					Vector3(bounds.size.x, Rooms.WALL_HEIGHT, bounds.size.y))
				var a: Vector2 = goals[i - 1]
				var b: Vector2 = goals[i]
				if box.intersects_segment(Vector3(a.x, RECON_HEIGHT, a.y), Vector3(b.x, RECON_HEIGHT, b.y)) != null:
					count += 1
					break
	return count


func _offset(patrol: Patrol) -> Vector3:
	var point: Vector2 = patrol.goals[patrol.goal]
	var pos := patrol.body.position
	return Vector3(point.x - pos.x, 0, point.y - pos.z)


func _desired(patrol: Patrol, delta: float) -> Vector3:
	if patrol.hover > 0.0:
		patrol.hover -= delta
		if patrol.hover > 0.0:
			return Vector3.ZERO
		patrol.goal = (patrol.goal + 1) % patrol.goals.size()
		patrol.body.set_meta("nav_paused", false)
	var offset := _offset(patrol)
	if offset.length() <= ARRIVAL:
		patrol.hover = HOVER_SECONDS if patrol.goal % SCAN_INTERVAL == 0 else STOP_SECONDS
		patrol.body.set_meta("nav_paused", true)
		return Vector3.ZERO
	return offset.normalized() * patrol.speed


func _fly(safe: Vector3, patrol: Patrol) -> void:
	_step_flight(patrol, safe, get_physics_process_delta_time())


func _step_flight(patrol: Patrol, safe: Vector3, delta: float) -> void:
	var body := patrol.body
	var velocity := safe.slide(Vector3.UP)
	body.position += velocity * delta
	body.position.y = patrol.height + BOB_HEIGHT * sin(TAU * BOB_HZ * _time + patrol.phase)
	var weight := minf(delta * TURN_RATE, 1.0)
	if not velocity.is_zero_approx():
		var yaw := atan2(-velocity.x, -velocity.z)
		var lateral := body.basis.x.dot(velocity - patrol.previous_velocity)
		patrol.bank = clampf(patrol.bank - lateral * BANK_GAIN, -MAX_BANK, MAX_BANK)
		body.rotation.y = lerp_angle(body.rotation.y, yaw, weight)
		patrol.previous_velocity = velocity
	patrol.bank = lerpf(patrol.bank, 0.0, weight)
	body.rotation.z = patrol.bank


func _update_recon(patrol: Patrol, index: int) -> void:
	var body := patrol.body
	var pos := body.position
	var sweep := _time * SCAN_SPEED + index
	var target := pos.slide(Vector3.UP) + Vector3(sin(sweep), 0, cos(sweep * 0.7)) * SCAN_RADIUS
	var aim := body.transform.affine_inverse() * target - patrol.gimbal.position
	patrol.gimbal.basis = Basis.looking_at(aim, Vector3.FORWARD)
	var reach := minf(aim.length(), SEARCH_RANGE)
	patrol.cone.scale = Vector3.ONE * reach
	patrol.cone.position.z = -0.5 * reach


func _physics_process(delta: float) -> void:
	for patrol in _patrols:
		patrol.agent.velocity = _desired(patrol, delta)
		# With no path target, the agent skips forwarding its velocity to avoidance.
		NavigationServer3D.agent_set_velocity(patrol.agent.get_rid(), patrol.agent.velocity)
	if not _driving:
		if _nav_wait <= 0.0:
			return
		_nav_wait -= delta
		var nav := get_tree().get_first_node_in_group("hub_nav")
		if nav == null or not nav.get_meta("level_ready", false):
			return
		var map := _rover_agent.get_navigation_map()
		if not map.is_valid() or NavigationServer3D.map_get_iteration_id(map) == 0:
			return
		if not NavigationServer3D.map_get_closest_point_owner(map, _rover.global_position).is_valid():
			return
		_driving = true
		_next_corner()
	_update_rover(delta)


func _next_corner() -> void:
	_corner = (_corner + 1) % CORNERS.size()
	var map := _rover_agent.get_navigation_map()
	_rover_agent.target_position = NavigationServer3D.map_get_closest_point(map, to_global(CORNERS[_corner]))
	_turn_start = _rover.rotation.y
	_turn = TURN_SECONDS
	_rover.set_meta("nav_paused", true)
	_rover_agent.velocity = Vector3.ZERO


func _update_rover(delta: float) -> void:
	var next := _rover_agent.get_next_path_position()
	var direction := (next - _rover.global_position).slide(Vector3.UP).normalized()
	if _turn > 0.0:
		_turn = maxf(_turn - delta, 0.0)
		var yaw := atan2(-direction.x, -direction.z)
		_rover.rotation.y = lerp_angle(_turn_start, yaw, smoothstep(0.0, TURN_SECONDS, TURN_SECONDS - _turn))
		if _turn == 0.0:
			_rover.set_meta("nav_paused", false)
		return
	if _rover_agent.is_navigation_finished():
		_next_corner()
	else:
		_rover_agent.velocity = direction * ROVER_SPEED


func _drive(safe: Vector3) -> void:
	if not _driving or _turn > 0.0 or safe.is_zero_approx():
		return
	var delta := get_physics_process_delta_time()
	var pos := _rover.global_position + safe.slide(Vector3.UP) * delta
	_rover.global_position = NavigationServer3D.map_get_closest_point(_rover_agent.get_navigation_map(), pos)
	_rover.rotation.y = lerp_angle(_rover.rotation.y, atan2(-safe.x, -safe.z), minf(delta * TURN_RATE, 1.0))


func _process(delta: float) -> void:
	_time += delta
	for i in _rotors.size():
		_rotors[i].rotation.y = _time * ROTOR_SPEED * (1 if i % 2 == 0 else -1)
	for i in RECON_COUNT:
		_update_recon(_patrols[i], i)
	_sling.rotation.z = SWAY_ANGLE * sin(_time * SWAY_SPEED)
	_brush.rotation.y = _time * BRUSH_SPEED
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
	var ok: bool = _crossings() == 0 and part._patrols.size() == RECON_COUNT + 1
	ok = ok and part._rotors.size() == 18 and part._vents.size() == 2
	ok = ok and part._rover.is_in_group("nav_actor")
	var patrol: Patrol = part._patrols[0]
	var initial: float = part._offset(patrol).length()
	for frame in roundi(TEST_SECONDS / TEST_DELTA):
		part._time += TEST_DELTA
		part._step_flight(patrol, part._desired(patrol, TEST_DELTA), TEST_DELTA)
		ok = ok and absf(patrol.body.position.y - RECON_HEIGHT) <= BOB_HEIGHT + 0.001
	ok = ok and patrol.goal == 1 and part._offset(patrol).length() < initial
	root.free()
	return ok
