extends Node3D
## Visual-only lane demonstrations. The hub rooms loader runs after the hub builder.

signal lap_completed(runner_index: int)

const COUNT := 3
const SEED := 93147
const RATE_MIN := 0.9
const RATE_MAX := 1.1
const STAGGER := 6.0
const REST := 4.0
const START := Vector3(0, 0, -6)
const FINISH := Vector3(0, 0, -54)
const EDGE := 11.0
const SPRINT := 6.5
const JOG := 3.0
const VAULT_TIME := 0.6
const SLIDE_TIME := 0.8
const WALL_TIME := 1.2
const JUMP_TIME := 0.85
const ROLL_TIME := 0.55
const ROLL_LENGTH := 2.1
const WALL_OFFSET := 0.57
const WALL_RISE := 1.35
const JUMP_RISE := 1.6
const VAULT_HEIGHT := 0.9
const SLIDE_HEIGHT := 0.5
const HIP_HEIGHT := 0.86
const STRIDE_HZ := 9.0
const JOG_HZ := 1.55
const BOB := 0.047
const LEAN := 12.0
const JOG_LEAN := 17.0
const JOG_SWING := 0.52
const VAULT_PITCH := 65.0
const ROLL_PITCH := 56.0
const VAULT_TUCK := 0.51
const ROLL_TUCK := 0.31
const HIP_SWING := 48.0
const ARM_SWING := 43.0
const PACK_SWAY := 5.0
const HAND_PLANT_WINDOW := 0.08
const ARM_LENGTH := 0.31
const FOREARM_LENGTH := 0.33
const WALL_LEAN := 20.0
const SLIDE_LEAN := 70.0
const TURN_RATE := 13.0
const AVOID_RADIUS := 3.0
const AVOID_DISTANCE := 1.2
const STEER_SPEED := 5.5
const POSE_RAMP := 0.23
const SLIDE_PUFF := 0.18
const WALL_DUST_MARGIN := 0.12
const PUFF_MIN_SPEED := 0.45
const PUFF_MAX_SPEED := 1.25
const PUFF_GRAVITY := 2.0
const PUFF_LIFE := 0.32
const PUFF_STEPS := 4
const OLIVE := Color(0.30, 0.31, 0.27)
const STEEL := Color(0.16, 0.16, 0.17)
const RED := Color(0.69, 0.16, 0.16)
const BLUE := Color(0.18, 0.44, 0.82)
const DUST := Color(0.6, 0.58, 0.55)


class Drill:
	var kind: String
	var center: Vector3
	var length: float
	var slack := 0.0
	var side: float

	func _init(action: String, point: Vector3, span: float, wall_side := 0.0) -> void:
		kind = action
		center = point
		length = span
		side = wall_side


class Segment:
	var kind: String
	var start: Vector3
	var end: Vector3
	var duration: float
	var rise: float
	var side: float


class Runner extends Node3D:
	var hips: Node3D
	var chest: Node3D
	var pack: Node3D
	var arms: Array[Node3D] = []
	var elbows: Array[Node3D] = []
	var legs: Array[Node3D] = []
	var knees: Array[Node3D] = []
	var puff: CPUParticles3D
	var trail: CPUParticles3D
	var index := 0
	var elapsed := 0.0
	var delay := 0.0
	var rate := 1.0
	var phase := 0.0
	var steps := 0
	var offset := 0.0


var _rng := RandomNumberGenerator.new()
var _route: Array[Segment] = []
var _runners: Array[Runner] = []
var _materials: Dictionary = {}
var _enabled := true


func _ready() -> void:
	var drills: Array[Drill] = []
	if is_inside_tree():
		_scan(get_tree().root, drills)
	var source := "fallback" if drills.is_empty() else "tree"
	_build(drills)
	print("PARKOUR_RUNNERS runners=3 route_points=%d source=%s" % [_route.size() + 1, source])


func set_enabled(on: bool) -> void:
	_enabled = on
	visible = on
	set_process(on)
	for runner in _runners:
		if not on:
			runner.trail.emitting = false
			runner.puff.emitting = false


# The builder tags bodies, while dressed lanes may name only their meshes.
func _scan(node: Node, found: Array[Drill], lane := false) -> void:
	if node == self or node.is_in_group("demo_runner"):
		return
	lane = lane or node.is_in_group("parkour_lane")
	if node is MeshInstance3D and node.mesh != null:
		var parent := node.get_parent()
		var label := str(node.name).to_lower()
		if lane and parent != null:
			label += " " + str(parent.name).to_lower()
		for tag in ["wallrun", "vault", "mantle", "slide", "ramp", "rail", "block"]:
			if node.is_in_group(tag) or (parent != null and parent.is_in_group(tag)):
				label = tag
				break
		var bounds: AABB = (global_transform.affine_inverse() * node.global_transform) * node.get_aabb()
		_obstacle(found, label, bounds, lane)
	elif lane and node is Node3D and (node is Marker3D or node.get_child_count() == 0):
		_obstacle(found, str(node.name).to_lower(), AABB(to_local(node.global_position), Vector3.ZERO), true)
	for child in node.get_children():
		_scan(child, found, lane)


func _obstacle(found: Array[Drill], label: String, box: AABB, lane: bool) -> void:
	var p := box.get_center()
	var size := box.size
	if absf(p.x) > 8.0 or p.z < -55.0 or p.z > -5.0:
		return
	if size != Vector3.ZERO and minf(size.x, size.z) < 0.06 and label in ["wallrun", "vault", "mantle"]:
		return
	if "wall" in label or (lane and size.y > 2.5 and size.z > size.x):
		var side := -1.0 if p.x < 0.0 else 1.0
		p.x -= side * (size.x * 0.5 + WALL_OFFSET)
		var length := WALL_TIME * SPRINT
		if size.z > 0.0:
			length = minf(length, size.z)
		var wall := Drill.new("wallrun", p, length, side)
		wall.slack = maxf(0.0, size.z - length) * 0.5
		found.append(wall)
	elif "rail" in label or "bar" in label or "slide" in label or (lane and box.position.y > 0.6):
		found.append(Drill.new("slide", p, maxf(size.z, SLIDE_TIME * SPRINT)))
	elif "ramp" in label or "mantle" in label or "gap" in label:
		p.y = maxf(JUMP_RISE, box.end.y + 0.35)
		found.append(Drill.new("jump", p, maxf(size.z, JUMP_TIME * SPRINT)))
	elif "block" in label or "vault" in label or (lane and size.y > 0.35):
		p.y = box.end.y if size.y > 0 else VAULT_HEIGHT
		found.append(Drill.new("vault", p, maxf(size.z + 2.0, VAULT_TIME * SPRINT)))


func _south_first(a: Drill, b: Drill) -> bool:
	return a.center.z > b.center.z


func _build(drills: Array[Drill]) -> void:
	_rng.seed = SEED
	var fallback := drills.is_empty()
	var defaults: Array[Drill] = [
		Drill.new("vault", Vector3(-1.3, VAULT_HEIGHT, -22), SPRINT * VAULT_TIME),
		Drill.new("slide", Vector3(1.3, 1.1, -38), SPRINT * SLIDE_TIME),
		Drill.new("wallrun", Vector3(-2.9, 0, -30), SPRINT * WALL_TIME, -1.0),
		Drill.new("jump", Vector3(1.0, JUMP_RISE, -49), SPRINT * JUMP_TIME),
	]
	if fallback:
		defaults[0].center.z = -13.0
		defaults[1].center.z = -21.0
		defaults[3].center.z = -42.0
	for drill in defaults:
		if drills.any(func(d: Drill) -> bool: return d.kind == drill.kind):
			continue
		# Keep missing demonstrations in open stretches between real obstacles.
		if not drills.is_empty():
			_find_space(drill, drills)
		drills.append(drill)
		_guide(drill)
	drills.sort_custom(_south_first)
	_plan(drills)
	for i in COUNT:
		var runner := _figure(i)
		runner.delay = i * STAGGER
		runner.rate = _rng.randf_range(RATE_MIN, RATE_MAX)
		runner.position = _queue_position(i)
		_runners.append(runner)
		_pose(runner, "wait", 0.0, 0.0)
	set_enabled(_enabled)


func _find_space(drill: Drill, drills: Array[Drill]) -> void:
	var best := INF
	var preferred := drill.center.z
	for depth in range(10, 51):
		var z := -float(depth)
		var cost := absf(z - preferred)
		for other in drills:
			var gap := absf(z - other.center.z) - (drill.length + other.length) * 0.5
			cost += maxf(0.0, 1.0 - gap) * 10.0
		if cost < best:
			best = cost
			drill.center.z = z


func _plan(drills: Array[Drill]) -> void:
	var cursor := START
	for i in drills.size():
		var d := drills[i]
		# Use the south end of a long wall if the next stunt needs runway.
		if d.slack > 0.0 and i + 1 < drills.size():
			var following := drills[i + 1]
			var gap := d.center.z - following.center.z - (d.length + following.length) * 0.5
			var room := maxf(0.0, cursor.z - d.center.z - d.length * 0.5)
			d.center.z += clampf(1.0 - gap, 0.0, minf(d.slack, room * 0.5))
		var z := d.center.z
		var next_z := FINISH.z
		for j in range(i + 1, drills.size()):
			if drills[j].center.z < z - 0.5:
				next_z = (z + drills[j].center.z) * 0.5
				break
		var half := minf(d.length * 0.5, minf(cursor.z - z, z - next_z) - 0.1)
		if half <= 0.1:
			continue
		var entry := Vector3(d.center.x, 0, z + half)
		var exit := Vector3(d.center.x, 0, z - half)
		_move("sprint", cursor, entry, SPRINT)
		var seconds := WALL_TIME
		match d.kind:
			"vault": seconds = VAULT_TIME
			"slide": seconds = SLIDE_TIME
			"jump": seconds = JUMP_TIME
		_add(d.kind, entry, exit, seconds, d.center.y, d.side)
		cursor = exit
		if d.kind == "jump":
			var landing := cursor + Vector3.FORWARD * minf(ROLL_LENGTH, cursor.z - next_z)
			if next_z == FINISH.z and landing.z - FINISH.z < 0.5:
				landing = FINISH
			_add("land_roll", cursor, landing, ROLL_TIME)
			cursor = landing
	_move("sprint", cursor, FINISH, SPRINT)
	var far := Vector3(EDGE, 0, FINISH.z)
	var near := Vector3(EDGE, 0, START.z)
	_move("jog", FINISH, far, JOG)
	_move("jog", far, near, JOG)
	_move("jog", near, START, JOG)
	_add("wait", START, START, REST)


func _move(kind: String, a: Vector3, b: Vector3, speed: float) -> void:
	if not a.is_equal_approx(b):
		_add(kind, a, b, a.distance_to(b) / speed)


func _add(kind: String, a: Vector3, b: Vector3, seconds: float, rise := 0.0, side := 0.0) -> void:
	var segment := Segment.new()
	segment.kind = kind
	segment.start = a
	segment.end = b
	segment.duration = seconds
	segment.rise = rise
	segment.side = side
	_route.append(segment)


# Broken chalk-like outlines identify missing drills without adding solid props.
func _guide(d: Drill) -> void:
	if d.kind == "jump":
		return
	var guide := _pivot(self, Vector3(d.center.x, 0, d.center.z))
	guide.name = "DrillGuide"
	if d.kind == "wallrun":
		for i in 12:
			_box(guide, Vector3(d.side * WALL_OFFSET, WALL_RISE, (i - 5.5) * d.length / 12.0), Vector3(0.04, 0.1, 0.35), DUST)
		return
	for i in 7:
		_box(guide, Vector3((i - 3) * 0.3, d.center.y, 0), Vector3(0.22, 0.05, 0.07), DUST)
	for side in [-1.0, 1.0]:
		_box(guide, Vector3(side, d.center.y * 0.5, 0), Vector3(0.035, d.center.y, 0.035), STEEL)
	if d.kind == "vault":
		for y in [0.2, 0.5, 0.75]:
			_box(guide, Vector3(0, y, 0), Vector3(2, 0.06, 0.35), OLIVE)


func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	return joint


func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.94
		mat.uv1_triplanar = true
		_materials[color] = mat
	return _materials[color]


func _box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	shape.material = _material(color)
	part.mesh = shape
	part.position = at
	part.set_meta("surface", "fabric_tech")
	part.add_to_group("no_material_pass")
	parent.add_child(part)
	return part


func _figure(i: int) -> Runner:
	var r := Runner.new()
	r.name = "DemoRunner%d" % (i + 1)
	r.add_to_group("demo_runner")
	add_child(r)
	var accent := BLUE if i == 1 else RED
	r.hips = _pivot(r, Vector3.UP * HIP_HEIGHT)
	r.chest = _pivot(r.hips, Vector3.ZERO)
	_box(r.hips, Vector3.ZERO, Vector3(0.35, 0.16, 0.24), STEEL)
	_box(r.chest, Vector3(0, 0.31, 0), Vector3(0.39, 0.55, 0.25), OLIVE)
	_box(r.chest, Vector3(0, 0.35, -0.13), Vector3(0.34, 0.36, 0.09), STEEL)
	_box(r.chest, Vector3(0, 0.7, -0.04), Vector3(0.23, 0.27, 0.23), STEEL)
	_box(r.chest, Vector3(0, 0.81, -0.04), Vector3(0.3, 0.16, 0.33), OLIVE)
	_box(r.chest, Vector3(0, 0.76, -0.04), Vector3(0.31, 0.03, 0.34), accent)
	r.pack = _pivot(r.chest, Vector3(0, 0.32, 0.18))
	_box(r.pack, Vector3.ZERO, Vector3(0.11, 0.52, 0.08), STEEL)
	_box(r.pack, Vector3(0, 0.33, 0), Vector3(0.045, 0.24, 0.05), STEEL)
	_box(r.pack, Vector3(-0.09, -0.02, 0), Vector3(0.15, 0.08, 0.06), STEEL)
	for side in [-1.0, 1.0]:
		var arm := _pivot(r.chest, Vector3(side * 0.26, 0.52, 0))
		var elbow := _pivot(arm, Vector3.DOWN * ARM_LENGTH)
		var leg := _pivot(r.hips, Vector3(side * 0.11, 0, 0))
		var knee := _pivot(leg, Vector3(0, -0.4, 0))
		r.arms.append(arm)
		r.elbows.append(elbow)
		leg.rotation_order = EULER_ORDER_ZXY
		r.legs.append(leg)
		r.knees.append(knee)
		_box(arm, Vector3(0, -0.13, 0), Vector3(0.15, 0.34, 0.18), OLIVE)
		_box(arm, Vector3(0, -0.11, 0), Vector3(0.16, 0.045, 0.19), accent)
		_box(elbow, Vector3(0, -0.16, 0), Vector3(0.12, 0.34, 0.14), OLIVE)
		_box(elbow, Vector3.DOWN * FOREARM_LENGTH, Vector3(0.13, 0.12, 0.15), STEEL)
		_box(leg, Vector3(0, -0.2, 0), Vector3(0.19, 0.42, 0.21), OLIVE)
		_box(knee, Vector3(0, -0.18, 0), Vector3(0.16, 0.39, 0.17), OLIVE)
		_box(knee, Vector3(0, -0.39, -0.045), Vector3(0.18, 0.14, 0.28), STEEL)
	r.puff = _particles(r, true)
	r.trail = _particles(r, false)
	return r


func _particles(r: Runner, burst: bool) -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	dust.emitting = false
	dust.one_shot = burst
	dust.explosiveness = 0.95 if burst else 0.0
	dust.amount = 5 if burst else 12
	dust.lifetime = PUFF_LIFE
	dust.local_coords = false
	dust.direction = Vector3.UP
	dust.spread = 65.0
	dust.gravity = Vector3.DOWN * PUFF_GRAVITY
	dust.initial_velocity_min = PUFF_MIN_SPEED
	dust.initial_velocity_max = PUFF_MAX_SPEED
	dust.scale_amount_min = 0.45
	dust.scale_amount_max = 1.0
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(DUST, 0.55), Color(DUST, 0)])
	dust.color_ramp = fade
	var grain := BoxMesh.new()
	grain.size = Vector3(0.08, 0.06, 0.08)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.uv1_triplanar = true
	grain.material = mat
	dust.mesh = grain
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.set_meta("surface", "fabric_tech")
	dust.add_to_group("no_material_pass")
	r.add_child(dust)
	return dust


func _queue_position(i: int) -> Vector3:
	return START + Vector3.RIGHT * [0.0, -1.25, 1.25][i]


func _process(delta: float) -> void:
	if not _enabled:
		return
	var players: Array[Node] = []
	if is_inside_tree():
		players = get_tree().get_nodes_in_group("player")
	for i in _runners.size():
		_advance(_runners[i], i, delta, players)


func _advance(r: Runner, i: int, delta: float, players: Array[Node]) -> void:
	if r.delay > 0.0:
		var hold := minf(delta, r.delay)
		r.delay -= hold
		delta -= hold
		if delta <= 0.0:
			return
	var active_delta := delta
	var s := _route[r.index]
	while delta > 0.0:
		var rate := 1.0 if s.kind == "wait" else r.rate
		var remaining := (s.duration - r.elapsed) / rate
		if delta < remaining:
			r.elapsed += delta * rate
			break
		delta -= remaining
		r.elapsed = 0.0
		r.index = (r.index + 1) % _route.size()
		if r.index == 0:
			r.rate = _rng.randf_range(RATE_MIN, RATE_MAX)
		s = _route[r.index]
		if s.kind == "wait":
			lap_completed.emit(i)
	var t := clampf(r.elapsed / s.duration, 0.0, 1.0)
	var p := s.start.lerp(s.end, t)
	if r.index == 0:
		p.x += (_queue_position(i).x - START.x) * (1.0 - t)
	elif s.kind == "wait":
		p = _queue_position(i)
	elif s.kind == "jog" and s.end == START:
		p.x += (_queue_position(i).x - START.x) * t
	var arc := 4.0 * t * (1.0 - t)
	var weight := smoothstep(0.0, POSE_RAMP, minf(t, 1.0 - t))
	match s.kind:
		"vault": p.y = s.rise * arc
		"jump": p.y = s.rise * arc
		"wallrun": p.y = WALL_RISE * (0.8 * weight + 0.2 * arc)
	_steer(r, p, players, active_delta)
	var direction := s.end - s.start
	var yaw := atan2(-direction.x, -direction.z) if direction != Vector3.ZERO else 0.0
	r.rotation.y = lerp_angle(r.rotation.y, yaw, 1.0 - exp(-TURN_RATE * active_delta))
	_stride(r, s, t, active_delta * r.rate)
	_pose(r, s.kind, t, s.side)


func _steer(r: Runner, p: Vector3, players: Array[Node], delta: float) -> void:
	var target := 0.0
	var nearest := AVOID_RADIUS
	for player in players:
		if not player is Node3D or not player.is_inside_tree():
			continue
		var local := to_local(player.global_position)
		var distance := p.distance_to(local)
		if distance < nearest:
			nearest = distance
			target = AVOID_DISTANCE if p.x >= local.x else -AVOID_DISTANCE
	r.offset = move_toward(r.offset, target, STEER_SPEED * delta)
	r.position = p + Vector3.RIGHT * r.offset


func _stride(r: Runner, s: Segment, t: float, dt: float) -> void:
	var moving := s.kind in ["jog", "sprint", "wallrun"]
	var wall := s.kind == "wallrun"
	r.trail.position = Vector3(s.side * WALL_OFFSET, 0.14, 0)
	r.trail.emitting = r.is_inside_tree() and wall and t > WALL_DUST_MARGIN and t < 1.0 - WALL_DUST_MARGIN
	if moving:
		var before := floori(r.phase / PI)
		r.phase += dt * TAU * (JOG_HZ if s.kind == "jog" else STRIDE_HZ)
		var after := floori(r.phase / PI)
		if after != before and not wall:
			r.steps += after - before
			if r.steps >= PUFF_STEPS and r.is_inside_tree():
				r.steps %= PUFF_STEPS
				r.puff.position = Vector3(0.11 if after % 2 else -0.11, 0.05, 0)
				r.puff.restart()
	elif r.is_inside_tree() and s.kind == "slide" and t >= SLIDE_PUFF and r.elapsed - dt < s.duration * SLIDE_PUFF:
		r.puff.position = Vector3(0, 0.05, 0.26)
		r.puff.restart()


func _pose(r: Runner, kind: String, t: float, side: float) -> void:
	var blend := smoothstep(0.0, POSE_RAMP, minf(t, 1.0 - t))
	var slide := blend if kind == "slide" else 0.0
	var wall := blend if kind == "wallrun" else 0.0
	var vault := sin(PI * t) if kind == "vault" else 0.0
	var jump := sin(PI * t) if kind == "jump" else 0.0
	var roll := blend if kind == "land_roll" else 0.0
	var jog := kind == "jog"
	var idle := kind == "wait"
	var stride := 0.0 if idle else (JOG_SWING if jog else 1.0)
	stride *= 1.0 - maxf(maxf(slide, vault), maxf(jump, roll))
	var wave := sin(r.phase) * stride
	var height := HIP_HEIGHT + BOB * absf(wave)
	height = lerpf(height, SLIDE_HEIGHT, slide)
	height -= VAULT_TUCK * vault + ROLL_TUCK * roll
	r.hips.position.y = height
	r.hips.rotation.x = -TAU * t if kind == "land_roll" else 0.0
	var pitch := 0.0 if idle else (-JOG_LEAN if jog else -LEAN)
	pitch = lerpf(pitch, SLIDE_LEAN, slide)
	pitch -= VAULT_PITCH * vault + ROLL_PITCH * roll
	r.chest.rotation_degrees = Vector3(pitch, 6.0 * wave, -side * WALL_LEAN * wall)
	r.pack.rotation_degrees.z = -32.0 + PACK_SWAY * wave + 3.0 * jump
	var plant := _plant(r, t, pitch) if vault > 0.0 else Vector2.ZERO
	for j in 2:
		var sign_x := -1.0 if j == 0 else 1.0
		var swing := sign_x * wave
		var thigh := HIP_SWING * swing + 13.0 * stride
		var knee := -22.0 * stride + minf(0.0, swing) * 38.0
		var arm := -ARM_SWING * swing - 16.0 * stride
		var elbow := 65.0 * stride
		thigh += 65.0 * slide + 108.0 * vault + 112.0 * roll + (42.0 + sign_x * 24.0) * jump
		knee -= 10.0 * slide + 124.0 * vault + 126.0 * roll + 58.0 * jump
		arm += 108.0 * jump + 108.0 * roll + 8.0 * slide
		elbow += 39.0 * roll + 25.0 * jump
		if vault > 0.0:
			arm = lerpf(arm, plant.x, vault)
			elbow = lerpf(elbow, plant.y, vault)
		# Shorten the wall stride so the planted boot reaches the face.
		thigh *= 1.0 - 0.5 * wall
		knee *= 1.0 - 0.5 * wall
		var reach := WALL_OFFSET - 0.08 - sign_x * side * 0.11
		var extension := 0.4 * cos(deg_to_rad(thigh)) + 0.39 * cos(deg_to_rad(thigh + knee))
		var spread := asin(clampf(reach / maxf(extension, 0.01), 0.0, 1.0))
		r.legs[j].rotation = Vector3(deg_to_rad(thigh), 0, side * wall * spread)
		r.knees[j].rotation_degrees.x = knee
		r.arms[j].rotation_degrees = Vector3(arm, 0, sign_x * (6.0 + 28.0 * jump))
		r.elbows[j].rotation_degrees.x = elbow


# Solve the shoulder and elbow in the sagittal plane. Limit the reach
# outside the contact window so the hands release as the hips pass over.
func _plant(r: Runner, t: float, pitch: float) -> Vector2:
	var segment := _route[r.index]
	var along := clampf(t - 0.5, -2.0 * HAND_PLANT_WINDOW, 0.0)
	var shoulder := r.chest.transform * r.arms[0].position + r.hips.position
	var down := shoulder.y + r.position.y - segment.rise - 0.05
	var forward := shoulder.z - along * (segment.start.z - segment.end.z)
	var distance_sq := down * down + forward * forward
	var lengths_sq := ARM_LENGTH * ARM_LENGTH + FOREARM_LENGTH * FOREARM_LENGTH
	var bend := acos(clampf((distance_sq - lengths_sq) / (2.0 * ARM_LENGTH * FOREARM_LENGTH), -1.0, 1.0))
	var offset := atan2(FOREARM_LENGTH * sin(bend), ARM_LENGTH + FOREARM_LENGTH * cos(bend))
	return Vector2(rad_to_deg(atan2(forward, down) - offset) - pitch, rad_to_deg(bend))


static func self_test() -> bool:
	var root := Node3D.new()
	var demo = new()
	root.add_child(demo)
	demo._build([])
	var ok: bool = demo._runners.size() == COUNT
	var laps: Array[int] = []
	demo.lap_completed.connect(func(i: int) -> void: laps.append(i))
	for r: Runner in demo._runners:
		ok = ok and r.is_in_group("demo_runner") and r.get_groups().size() == 1
		ok = ok and r.find_children("*", "CollisionObject3D", true, false).is_empty()
	demo.set_enabled(false)
	demo._process(STAGGER)
	ok = ok and demo._runners[0].position == START
	demo.set_enabled(true)
	demo._process(1.0)
	ok = ok and demo._runners[0].position.z < START.z and demo._runners[1].delay > 0
	for frame in 600:
		demo._process(0.1)
	for i in COUNT:
		ok = ok and laps.has(i)
	root.free()
	return ok
