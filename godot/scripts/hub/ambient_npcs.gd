extends Node3D
## Ambient hub occupants. All poses use the factory's -Z forward convention.

const Factory = preload("res://scripts/game/soldier_factory.gd")
const HubRooms = preload("res://scripts/hub/hub_rooms.gd")
const OLIVE := Color(0.30, 0.31, 0.27)
const STEEL := Color(0.16, 0.16, 0.17)
const RED := Color(0.69, 0.16, 0.16)
const BLUE := Color(0.18, 0.44, 0.82)
const AMBER := Color(1.0, 0.72, 0.35)
const SPARK := Color(1.0, 0.85, 0.6)
const SEED := 70418
const LIMIT := 24
const MIN_GAP := 1.0
const DOOR_CLEARANCE := 1.2
const LANE_BUFFER := 3.0
const NEAR_DISTANCE := 25.0
const FAR_DISTANCE := 90.0
const UPDATE_INTERVAL := 4
const BREATH_HZ := 0.25
const BREATH_AMOUNT := 0.012
const SHIFT_MIN := 6.0
const SHIFT_MAX := 10.0
const SHIFT_WIDTH := 0.043
const HEAD_RATE := 0.52
const ADJUST_PERIOD := 13.0
const ADJUST_TIME := 1.5
const DRINK_PERIOD := 20.0
const DRINK_TIME := 3.6
const GESTURE_PERIOD := 4.8
const GESTURE_TIME := 2.1
const WALK_SPEED := 1.2
const PAUSE_MIN := 3.0
const PAUSE_MAX := 8.0
const NAV_TIMEOUT := 10.0
const NAV_RADIUS := 0.4
const NAV_HEIGHT := 1.8
const NAV_MAX_SPEED := 1.4
const PATH_DISTANCE := 0.5
const TARGET_DISTANCE := 0.6
const AVOIDANCE_LAYER := 1
const BODY_RADIUS := 0.35
const BODY_HEIGHT := 1.7
const DOOR_LAYER := 1
const TEST_FLOOR := Vector3(30, 1, 30)
const TEST_DISTANCE := 10.0
const TEST_DELTA := 1.0 / 60.0
const TEST_TIME_FACTOR := 1.5
const STRIDE_HZ := 0.9
const TURN_TIME := 0.25
const SWING := 0.42
const WORK_HZ := 1.6
const HAMMER_LIFT := 0.18
const KNEEL_LIFT := 0.07
const WELD_WIDTH := 0.065
const WELD_PERIOD := 4.5
const WELD_TIME := 2.7
const LIGHT_LIMIT := 3
const LIGHT_RANGE := 3.0
const LIGHT_MIN := 0.6
const LIGHT_MAX := 1.4
const FLICKER_RATE := 46.0
const SPARK_COUNT := 12
const SPARK_LIFE := 0.32
const SPARK_GRAVITY := 9.8
const SPARK_SPREAD := 65.0
const SPARK_SPEED := 2.2
const SEAT_OFFSET := 0.11
const CROUCH_HEIGHT := 0.32
const UPPER_ARM := 0.28
const FOREARM := 0.26

# Seat origins are cushion tops, as in room_briefing. Yaw is in degrees.
const WALK_START_A := Vector3(-30.6, 0, 26)
const WALK_START_B := Vector3(-29.4, 0, 50)
const SLOTS := [
	[Vector3(-4.45, 0.529, 18), 176, "sit"],
	[Vector3(-4.35, 0, 23.9), 166, "idle"],
	[Vector3(-50.75, 0, -40), -90, "talk", "speaker"],
	[Vector3(-49.25, 0, -40), 90, "talk"],
	# Armory benches after i08a2 (room rotated 90 degrees about Y and moved by (20, 0, 9)). Lounge seats removed: the lounge is deferred.
	[Vector3(27.68, 0, -41.7), 90, "tech_work"],
	[Vector3(27.68, 0, -43.35), 90, "tech_work"],
	# x=6 is a divider. Kneel at the adjacent station, behind the firing line.
	[Vector3(7.8, 0, 28.48), 180, "tech_work", "kneel"],
	[Vector3(-30, 0, 1.5), -90, "patrol_guard"],
	[Vector3(30, 0, 1.5), 90, "patrol_guard"],
	[Vector3(39.25, 0, 30), 0, "lean"],
	[Vector3(40.75, 0, 30), 0, "lean"],
	[WALK_START_A, 180, "walk"],
	[WALK_START_B, 0, "walk"],
]

const GOAL_SPOTS := [
	Vector3(-49, 0, 40), # Tech bay bench
	Vector3(31, 0, 40), # Motor pool
	Vector3(9, 0, 23), # Range approach
	HubRooms.ARMORY_TRANSFORM * Vector3(38, 0, 13.5),
	Vector3(-14, 0, 10), # Smoke break
	WALK_START_A,
	WALK_START_B,
]

const BRIEFING := [
	[Vector3(-55, 0, -16), -90, "idle", "speaker"],
	[Vector3(-52, 0.47, -17.35), 90, "sit"],
	[Vector3(-52, 0.47, -16), 90, "sit"],
	[Vector3(-52, 0.47, -14.65), 90, "sit"],
]


class Occupant extends Node3D:
	var joints := {}
	var pose: String
	var role: String
	var origin: Vector3
	var phase: float
	var shift_period: float
	var prop: Node3D
	var light: OmniLight3D
	var sparks: CPUParticles3D
	var agent: NavigationAgent3D
	var goal := -1
	var pause := 0.0
	var step_delta := 0.0
	var stride := 0.0
	var swing := 0.0


var _people: Array[Occupant] = []
var _rng := RandomNumberGenerator.new()
var _materials := {}
var _meshes := {}
var _lights := 0
var _elapsed := 0.0
var _frame := 0
var _nav_wait := 0.0
var _nav_ready := false
var _hub_nav: Node


func _ready() -> void:
	for i in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_populate(get_tree().get_nodes_in_group("npc_slot"))
	print("AMBIENT_NPCS figures=%d" % _people.size())


func _populate(markers: Array) -> void:
	_rng.seed = SEED
	_cache_uniform()
	var presenter := false
	var seats := 0
	for marker in markers:
		if not marker is Marker3D:
			continue
		var local: Transform3D = global_transform.affine_inverse() * marker.global_transform
		if not _clear_slot(local.origin):
			continue
		var pose := str(marker.get_meta("pose", "stand"))
		var role := ""
		if pose == "stand":
			pose = "idle"
			if "Presenter" in marker.name:
				role = "speaker"
				presenter = true
		elif pose == "work":
			pose = "tech_work"
		elif pose == "sit" and local.origin.distance_to(Vector3(-49, 0, -16)) < 9.0:
			seats += 1
		_spawn(local.origin, local.basis.get_euler().y, pose, role)
	for slot in SLOTS:
		_spawn(slot[0], deg_to_rad(slot[1]), slot[2], slot[3] if slot.size() > 3 else "")
	if not presenter:
		_spawn(BRIEFING[0][0], deg_to_rad(BRIEFING[0][1]), "idle", "speaker")
	for i in range(1, BRIEFING.size()):
		if seats >= 3:
			break
		if _spawn(BRIEFING[i][0], deg_to_rad(BRIEFING[i][1]), "sit", ""):
			seats += 1


# Room markers may come from a later dressing pass. Leave the lane buffers
# free of standing figures as well as the approaches to doors and pickups.
func _clear_slot(pos: Vector3) -> bool:
	var point := Vector2(absf(pos.x), pos.z)
	if point.x < 8 + LANE_BUFFER and point.y > -55 - LANE_BUFFER and point.y < -5 + LANE_BUFFER:
		return false
	if point.x < 10 + LANE_BUFFER and point.y > 30 - LANE_BUFFER:
		return false
	for prop in [Vector2(30, 0), Vector2(45, -30), Vector2(20, 15), Vector2(16, 40), Vector2(22, -45)]:
		if point.distance_to(prop) < DOOR_CLEARANCE:
			return false
	return pos.distance_to(Vector3(-35, 0, 25)) >= DOOR_CLEARANCE


func _spawn(pos: Vector3, yaw: float, pose: String, role: String) -> bool:
	if _people.size() >= LIMIT:
		return false
	for other in _people:
		if other.origin.distance_to(pos) < MIN_GAP:
			return false
	var team := "red" if pos.x < 0 else "blue"
	var kind := "tech" if pose in ["tech_work", "walk"] else "soldier"
	var person := _build_figure(team, kind) as Occupant
	person.pose = pose
	person.role = role
	person.origin = pos
	person.position = pos
	person.rotation.y = yaw
	person.phase = _rng.randf_range(0, TAU)
	person.shift_period = _rng.randf_range(SHIFT_MIN, SHIFT_MAX)
	person.name = "%s_%s_%02d" % [kind, pose, _people.size()]
	_equip(person)
	_animate(person)
	_setup_navigation(person)
	add_child(person)
	_people.append(person)
	return true


# Take one factory sample off-tree. Share its procedural meshes across the crowd,
# leaving the animation tree, team lights and gameplay scripts out of the scene.
func _cache_uniform() -> void:
	var factory := Factory.new()
	factory.default_weapon = ""
	var sample := factory.build_soldier("red")
	for bone in Factory.SoldierBody.BONES:
		var pieces: Array[Mesh] = []
		for part in sample.bone_meshes(bone[0]):
			if part.mesh != null and (part.name == "Mesh" or part.name.begins_with("Armor_")):
				pieces.append(part.mesh)
		_meshes[bone[0]] = pieces
	sample.free()
	factory.free()


func _build_figure(team: String, kind: String) -> Node3D:
	var person := Occupant.new()
	person.add_to_group("ambient_npc")
	var joints := person.joints
	joints[""] = person
	for bone in Factory.SoldierBody.BONES:
		var key: String = bone[0]
		var pivot := _pivot(joints[bone[1]], bone[2])
		pivot.name = key
		joints[key] = pivot
		var dark := key.ends_with("Foot") or key.ends_with("Hand") or key in ["Head", "Neck"]
		for i in _meshes[key].size():
			if kind == "tech" and i > 0 and key != "Head":
				continue
			var tint := STEEL if dark else OLIVE
			if i > 0:
				tint = OLIVE if key == "Head" else STEEL
			_mesh(pivot, _meshes[key][i], tint)
	joints.erase("")
	for side in ["Left", "Right"]:
		var arm: Node3D = joints[side + "UpperArm"]
		_box(arm, Vector3(0, -0.13, 0), Vector3(0.132, 0.022, 0.134), RED if team == "red" else BLUE)
	if kind == "tech":
		_box(joints.Chest, Vector3(0, 0.06, -0.11), Vector3(0.29, 0.26, 0.045), STEEL)
		_box(joints.Head, Vector3(0, 0.075, -0.114), Vector3(0.2, 0.11, 0.035), STEEL)
	return person


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pos
	parent.add_child(pivot)
	return pivot


func _mesh(parent: Node3D, shape: Mesh, tint: Color) -> MeshInstance3D:
	if not _materials.has(tint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tint
		mat.roughness = 0.9
		mat.uv1_triplanar = true
		_materials[tint] = mat
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = _materials[tint]
	part.set_meta("surface", "fabric_tech")
	part.add_to_group("no_material_pass")
	parent.add_child(part)
	return part


func _box(parent: Node3D, pos: Vector3, size: Vector3, tint: Color = STEEL) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	var part := _mesh(parent, shape, tint)
	part.position = pos
	return part


func _equip(p: Occupant) -> void:
	var j := p.joints
	var prop := _pivot(j.Chest, Vector3.ZERO)
	p.prop = prop
	match p.pose:
		"sit":
			j.Hips.position.y = SEAT_OFFSET
			for side in ["Left", "Right"]:
				var knee_angle := 1.38 if p.origin.y < 0.5 else 1.31
				j[side + "UpperLeg"].rotation.x = knee_angle
				j[side + "LowerLeg"].rotation.x = -knee_angle
			var cup := CylinderMesh.new()
			cup.top_radius = 0.05
			cup.bottom_radius = 0.044
			cup.height = 0.115
			cup.radial_segments = 12
			_mesh(prop, cup, Color(0.36, 0.36, 0.35))
			_box(prop, Vector3(0.057, 0, 0), Vector3(0.04, 0.064, 0.025))
		"lean":
			j.Spine.rotation.x = 0.21
			j.LeftUpperLeg.rotation.x = 0.86
			j.LeftLowerLeg.rotation.x = -1.94
			j.LeftFoot.rotation.x = 0.64
		"walk":
			_box(j.RightHand, Vector3(0.05, -0.08, 0), Vector3(0.03, 0.21, 0.28))
			_box(j.RightHand, Vector3(0.067, -0.08, 0), Vector3(0.01, 0.17, 0.24), OLIVE)
		"tech_work":
			if p.role == "kneel":
				j.Hips.position.y = CROUCH_HEIGHT
				j.Spine.rotation.x = -0.53
				for side in ["Left", "Right"]:
					j[side + "UpperLeg"].rotation.x = 1.32
					j[side + "LowerLeg"].rotation.x = -2.64
					j[side + "Foot"].rotation.x = 1.32
			else:
				j.Spine.rotation.x = -0.19
			_box(prop, Vector3(0, 0.06, 0.09), Vector3(0.035, 0.035, 0.23), OLIVE)
			_box(prop, Vector3(0, 0.056, 0), Vector3(0.07, 0.11, 0.055))
			if _lights < LIGHT_LIMIT:
				_welder(prop, p)
		_:
			_box(prop, Vector3.ZERO, Vector3(0.46, 0.104, 0.079))
			_box(prop, Vector3(-0.322, 0, 0), Vector3(0.21, 0.034, 0.034))
			_box(prop, Vector3(0.296, 0, 0), Vector3(0.16, 0.086, 0.062), OLIVE)
			_box(prop, Vector3(-0.04, -0.095, 0), Vector3(0.073, 0.13, 0.055))
			_box(prop, Vector3(0.08, 0.071, 0), Vector3(0.09, 0.045, 0.044))


func _welder(parent: Node3D, p: Occupant) -> void:
	_lights += 1
	var lamp := OmniLight3D.new()
	lamp.light_color = AMBER
	lamp.omni_range = LIGHT_RANGE
	lamp.position.y = 0.06
	lamp.shadow_enabled = false
	parent.add_child(lamp)
	p.light = lamp
	if DisplayServer.get_name() == "headless":
		return
	var sparks := CPUParticles3D.new()
	sparks.emitting = false
	sparks.amount = SPARK_COUNT
	sparks.lifetime = SPARK_LIFE
	sparks.direction = Vector3.UP
	sparks.spread = SPARK_SPREAD
	sparks.initial_velocity_min = SPARK_SPEED * 0.5
	sparks.initial_velocity_max = SPARK_SPEED
	sparks.gravity = Vector3.DOWN * SPARK_GRAVITY
	var shape := BoxMesh.new()
	shape.size = Vector3(0.009, 0.026, 0.009)
	var mat := StandardMaterial3D.new()
	mat.uv1_triplanar = true
	mat.albedo_color = SPARK
	mat.emission_enabled = true
	mat.emission = SPARK
	shape.material = mat
	sparks.mesh = shape
	sparks.set_meta("surface", "fabric_tech")
	sparks.add_to_group("no_material_pass")
	parent.add_child(sparks)
	p.sparks = sparks


func _process(delta: float) -> void:
	_elapsed += delta
	_frame += 1
	var camera: Camera3D
	if is_inside_tree() and DisplayServer.get_name() != "headless":
		camera = get_viewport().get_camera_3d()
	var eye := camera.global_position if camera != null else Vector3.ZERO
	for i in _people.size():
		var p := _people[i]
		var distance := eye.distance_squared_to(p.global_position) if camera != null else 0.0
		if distance > NEAR_DISTANCE * NEAR_DISTANCE and (_frame + i) % UPDATE_INTERVAL != 0:
			continue
		p.visible = distance <= FAR_DISTANCE * FAR_DISTANCE
		if p.visible:
			_animate(p, p.swing)
		elif p.sparks != null:
			p.sparks.emitting = false


func _setup_navigation(p: Occupant) -> void:
	if p.pose != "walk":
		var obstacle := NavigationObstacle3D.new()
		obstacle.radius = NAV_RADIUS
		obstacle.avoidance_enabled = true
		obstacle.avoidance_layers = AVOIDANCE_LAYER
		p.add_child(obstacle)
		return

	p.add_to_group("nav_actor")
	p.set_meta("nav_paused", true)
	var agent := NavigationAgent3D.new()
	agent.radius = NAV_RADIUS
	agent.height = NAV_HEIGHT
	agent.max_speed = NAV_MAX_SPEED
	agent.path_desired_distance = PATH_DISTANCE
	agent.target_desired_distance = TARGET_DISTANCE
	agent.avoidance_layers = AVOIDANCE_LAYER
	agent.avoidance_mask = AVOIDANCE_LAYER
	agent.avoidance_enabled = true
	agent.velocity_computed.connect(_move_actor.bind(p))
	p.agent = agent
	p.add_child(agent)

	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.set_collision_layer_value(DOOR_LAYER, true)
	var shape := CapsuleShape3D.new()
	shape.radius = BODY_RADIUS
	shape.height = BODY_HEIGHT
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = BODY_HEIGHT * 0.5
	body.add_child(collider)
	p.add_child(body)


func _on_nav_ready() -> void:
	_nav_ready = _nav_wait < NAV_TIMEOUT


func _physics_process(delta: float) -> void:
	if not _nav_ready:
		if _nav_wait >= NAV_TIMEOUT:
			return
		_nav_wait += delta
		if not is_instance_valid(_hub_nav):
			_hub_nav = get_tree().get_first_node_in_group("hub_nav")
			if _hub_nav == null:
				return
			if _hub_nav.has_signal("nav_ready"):
				_hub_nav.connect("nav_ready", _on_nav_ready, CONNECT_ONE_SHOT)
		if not _hub_nav.get_meta("level_ready", false):
			return
		_nav_ready = true
	var nav_map := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav_map) == 0:
		return
	for p in _people:
		if p.agent == null:
			continue
		p.pause -= delta
		if p.pause > 0.0:
			continue
		if p.get_meta("nav_paused") and not _pick_goal(p, nav_map):
			continue
		_steer(p, delta)


func _pick_goal(p: Occupant, nav_map: RID) -> bool:
	var choices := GOAL_SPOTS.size()
	var first := _rng.randi_range(0, choices - 1)
	# Reserve each destination through the pause so arrivals do not queue up.
	var occupied: Array[int] = []
	for other in _people:
		if other.agent != null:
			occupied.append(other.goal)
	for i in choices:
		var index := (first + i) % choices
		if index in occupied:
			continue
		var spot: Vector3 = to_global(GOAL_SPOTS[index])
		var target := NavigationServer3D.map_get_closest_point(nav_map, spot)
		if p.global_position.distance_to(target) > TARGET_DISTANCE:
			if not NavigationServer3D.map_get_closest_point_owner(nav_map, spot).is_valid():
				return false
			p.goal = index
			p.agent.target_position = target
			p.set_meta("nav_paused", false)
			return true
	return false


func _steer(p: Occupant, delta: float) -> void:
	var next := p.agent.get_next_path_position()
	if p.agent.is_navigation_finished():
		p.pause = _rng.randf_range(PAUSE_MIN, PAUSE_MAX)
		p.set_meta("nav_paused", true)
		p.swing = 0.0
		p.agent.velocity = Vector3.ZERO
		return
	p.step_delta = delta
	var direction := next - p.global_position
	direction.y = 0.0
	p.agent.velocity = direction.normalized() * WALK_SPEED


func _move_actor(safe_velocity: Vector3, p: Occupant) -> void:
	if p.get_meta("nav_paused"):
		return
	var delta := p.step_delta
	var pos := p.global_position + safe_velocity * delta
	pos.y = NavigationServer3D.map_get_closest_point(p.agent.get_navigation_map(), pos).y
	p.global_position = pos
	if not safe_velocity.is_zero_approx():
		var yaw := atan2(-safe_velocity.x, -safe_velocity.z)
		p.global_rotation.y = rotate_toward(p.global_rotation.y, yaw, PI * delta / TURN_TIME)
	var speed_ratio := safe_velocity.length() / WALK_SPEED
	p.stride += delta * speed_ratio * TAU * STRIDE_HZ
	p.swing = SWING * minf(speed_ratio, 1.0) * sin(p.stride + p.phase)


func _pulse(p: Occupant, period: float, duration: float) -> float:
	var t := fmod(_elapsed + p.phase * period / TAU, period)
	return sin(PI * minf(t / duration, 1.0)) ** 2


func _animate(p: Occupant, swing: float = 0.0) -> void:
	var j := p.joints
	var breath := sin(_elapsed * TAU * BREATH_HZ + p.phase)
	var glance := sin(_elapsed * HEAD_RATE + p.phase)
	var shift := sin(_elapsed * PI / p.shift_period + p.phase)
	j.Spine.scale.y = 1.0 + BREATH_AMOUNT * (0.5 + 0.5 * breath)
	j.Head.rotation.y = glance * 0.33
	j.Head.rotation.x = 0.035 * breath
	if p.pose not in ["sit", "walk", "tech_work"]:
		j.Hips.position.x = SHIFT_WIDTH * shift
		j.Spine.rotation.z = -0.05 * shift
		for side in ["Left", "Right"]:
			j[side + "UpperLeg"].rotation.z = -j.Hips.position.x / 0.8
	match p.pose:
		"walk":
			j.LeftUpperLeg.rotation.x = swing
			j.RightUpperLeg.rotation.x = -swing
			j.LeftLowerLeg.rotation.x = -maxf(0, swing) * 0.55
			j.RightLowerLeg.rotation.x = -maxf(0, -swing) * 0.55
			j.LeftUpperArm.rotation.x = -swing
			j.RightUpperArm.rotation.x = swing
			j.LeftLowerArm.rotation.x = 0.22
			j.RightLowerArm.rotation.x = 0.22
		"lean":
			_reach(p, "Left", Vector3(0.125, 0.01, -0.224))
			_reach(p, "Right", Vector3(-0.125, 0.098, -0.234))
		"sit":
			var sip := _pulse(p, DRINK_PERIOD, DRINK_TIME)
			j.Head.rotation.y *= 0.2
			j.Head.rotation.x = 0.09 - 0.13 * sip
			p.prop.position = Vector3(0.14, -0.12, -0.31).lerp(Vector3(0.028, 0.339, -0.175), sip)
			p.prop.rotation.x = sip * 0.54
			_reach(p, "Right", p.prop.position + Vector3(0.076, 0, 0))
			_reach(p, "Left", Vector3(-0.12, -0.159, -0.29))
		"tech_work":
			_work(p)
		_:
			var adjust := _pulse(p, ADJUST_PERIOD, ADJUST_TIME)
			var gesture := _pulse(p, GESTURE_PERIOD, GESTURE_TIME) if p.role == "speaker" else 0.0
			if p.pose == "talk":
				j.Head.rotation.y *= 0.28
				j.Head.rotation.x += gesture * 0.13
			elif p.pose == "patrol_guard":
				j.Head.rotation.y *= 1.5
			p.prop.position = Vector3(0, -0.02 + adjust * 0.08, -0.24)
			p.prop.rotation.z = -0.23 - adjust * 0.14
			_reach(p, "Left", p.prop.transform * Vector3(-0.145, 0, 0))
			var grip: Vector3 = p.prop.transform * Vector3(0.115, -0.03, 0)
			_reach(p, "Right", grip.lerp(Vector3(0.36, 0.26, -0.37), gesture))


# Solve a two-link arm in chest space, bending the elbow down and outward.
func _reach(p: Occupant, side: String, target: Vector3) -> void:
	var j := p.joints
	var upper: Node3D = j[side + "UpperArm"]
	var lower: Node3D = j[side + "LowerArm"]
	var hand: Node3D = j[side + "Hand"]
	var sign_x := -1.0 if side == "Left" else 1.0
	var offset: Vector3 = target - upper.position - upper.get_parent().position
	var axis := offset.normalized()
	var bend := Vector3(sign_x * 0.46, -1, 0.32).slide(axis).normalized()
	var length := clampf(offset.length(), 0.04, UPPER_ARM + FOREARM)
	var along := (length * length + UPPER_ARM * UPPER_ARM - FOREARM * FOREARM) / (2.0 * length)
	var elbow := axis * along + bend * sqrt(maxf(0, UPPER_ARM * UPPER_ARM - along * along))
	upper.quaternion = Quaternion(Vector3.DOWN, elbow.normalized())
	var forearm := (axis * length - elbow).normalized()
	lower.quaternion = upper.quaternion.inverse() * Quaternion(Vector3.DOWN, forearm)
	hand.quaternion = (upper.quaternion * lower.quaternion).inverse()


func _work(p: Occupant) -> void:
	var t := _elapsed + p.phase
	var welding := fmod(t, WELD_PERIOD) < WELD_TIME
	var stroke := 0.5 + 0.5 * sin(t * TAU * WORK_HZ)
	var kneel := p.role == "kneel"
	p.joints.Head.rotation.x = 0.55 if kneel else -0.23
	p.joints.Head.rotation.y *= 0.25
	# Keep the tool tip at tabletop height despite the chest pitch.
	var contact := Vector3(0.06, 0.365, -0.305) if kneel else Vector3(0.06, -0.196, -0.43)
	var upright := Basis(Vector3.RIGHT, -p.joints.Spine.rotation.x)
	var tip := contact
	if welding:
		tip.x += WELD_WIDTH * sin(t * WORK_HZ)
	else:
		tip.y += (KNEEL_LIFT if kneel else HAMMER_LIFT) * stroke
	p.prop.position = upright * tip
	p.prop.basis = upright.rotated(Vector3.RIGHT, 0.0 if welding or kneel else -stroke * 0.45)
	_reach(p, "Right", p.prop.transform * Vector3(0, 0.06, 0.13))
	_reach(p, "Left", upright * (contact + Vector3(-0.2, 0.06, 0.12)))
	if p.light != null:
		p.light.visible = welding
		p.light.light_energy = lerpf(LIGHT_MIN, LIGHT_MAX, 0.5 + 0.5 * sin(t * FLICKER_RATE))
	if p.sparks != null:
		p.sparks.emitting = welding


static func self_test() -> bool:
	var root := Node3D.new()
	var crowd = new()
	root.add_child(crowd)
	crowd._populate([])
	var ok: bool = crowd._people.size() == SLOTS.size() + BRIEFING.size()
	ok = ok and crowd._lights == LIGHT_LIMIT
	var walker: Occupant
	for person in crowd._people:
		ok = ok and person.is_in_group("ambient_npc")
		ok = ok and not (person.is_in_group("player") or person.is_in_group("bot") or person.is_in_group("enemy"))
		if person.pose == "walk":
			walker = person
			ok = ok and person.is_in_group("nav_actor") and person.agent != null
			ok = ok and person.find_children("*", "AnimatableBody3D", false, false).size() == 1
		else:
			ok = ok and person.find_children("*", "NavigationObstacle3D", false, false).size() == 1
		for part in person.find_children("*", "MeshInstance3D", true, false):
			ok = ok and part.is_in_group("no_material_pass") and part.get_meta("surface") == "fabric_tech"
	ok = ok and walker != null and crowd._test_navigation(walker)
	root.free()
	return ok


func _test_navigation(walker: Occupant) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var arena := Node3D.new()
	tree.root.add_child(arena)
	var floor_body := StaticBody3D.new()
	var box := BoxShape3D.new()
	box.size = TEST_FLOOR
	var collider := CollisionShape3D.new()
	collider.shape = box
	collider.position.y = -TEST_FLOOR.y * 0.5
	floor_body.add_child(collider)
	arena.add_child(floor_body)

	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, arena)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	if mesh.get_polygon_count() == 0:
		print("NAV skipped")
		arena.free()
		return true

	# The first forced update must include the region before any path query.
	var nav_map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_active(nav_map, true)
	NavigationServer3D.map_set_use_async_iterations(nav_map, false)
	var region := NavigationRegion3D.new()
	NavigationServer3D.region_set_use_async_iterations(region.get_rid(), false)
	region.navigation_mesh = mesh
	arena.add_child(region)
	region.set_navigation_map(nav_map)
	NavigationServer3D.map_force_update(nav_map)
	remove_child(walker)
	walker.position = NavigationServer3D.map_get_closest_point(nav_map, Vector3.ZERO)
	arena.add_child(walker)
	walker.agent.set_navigation_map(nav_map)
	var goal := walker.global_position + Vector3.RIGHT * TEST_DISTANCE
	walker.agent.target_position = goal
	walker.set_meta("nav_paused", false)
	for i in ceili(TEST_DISTANCE / WALK_SPEED * TEST_TIME_FACTOR / TEST_DELTA):
		_steer(walker, TEST_DELTA)
		# Synchronous tests do not pump the server's avoidance callbacks.
		_move_actor(walker.agent.velocity, walker)
		if walker.global_position.distance_to(goal) <= TARGET_DISTANCE:
			break
	var reached := walker.global_position.distance_to(goal) <= TARGET_DISTANCE
	arena.free()
	NavigationServer3D.free_rid(nav_map)
	return reached
