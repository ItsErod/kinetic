extends Node3D
## Samples the hub on a grid after physics is up and drops a Marker3D waypoint on every
## walkable floor with a free capsule above it. Markers are in group "bot_waypoint", named
## WP_n, with meta "kind" = "floor" or "ledge" (top of a mantle height box). When sampling is
## done a WaypointGraph child links them. Work is spread over physics frames.

const Tuning = preload("res://scripts/tuning.gd")
const WaypointGraph = preload("res://scripts/bots/waypoint_graph.gd")

var spacing := Tuning.BOT_NAV_SPACING
var graph: Node = null

var _row := 0
var _rows := 0
var _sampling := false
var _count := 0
var _capsule: CapsuleShape3D
var _ground_y := 0.0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		spacing = Tuning.BOT_NAV_SPACING_HEADLESS
	_rows = int(floor(Tuning.BOT_NAV_HALF_EXTENT * 2.0 / spacing)) + 1
	_capsule = CapsuleShape3D.new()
	_capsule.radius = Tuning.BOT_NAV_CLEAR_RADIUS
	_capsule.height = Tuning.BOT_NAV_CLEARANCE
	graph = WaypointGraph.new()
	graph.name = "WaypointGraph"
	# Diagonal neighbours must stay in reach on a coarse grid.
	graph.link_dist = maxf(Tuning.BOT_NAV_LINK_DIST, spacing * 1.5)
	add_child(graph)
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_ground_y = _find_ground_y()
	_sampling = true


func _physics_process(_delta: float) -> void:
	if not _sampling:
		return
	var space := get_world_3d().direct_space_state
	var end_row := mini(_row + Tuning.BOT_NAV_ROWS_PER_FRAME, _rows)
	while _row < end_row:
		var z := -Tuning.BOT_NAV_HALF_EXTENT + _row * spacing
		for c in _rows:
			if _count >= Tuning.BOT_NAV_MAX_POINTS:
				break
			var x := -Tuning.BOT_NAV_HALF_EXTENT + c * spacing
			_sample(space, x, z)
		_row += 1
	if _row >= _rows or _count >= Tuning.BOT_NAV_MAX_POINTS:
		_sampling = false
		graph.build_from_group()


func _find_ground_y() -> float:
	var space := get_world_3d().direct_space_state
	var hit := _ray_down(space, Vector3(0, Tuning.BOT_NAV_RAY_TOP, 0), Tuning.BOT_NAV_RAY_BOTTOM)
	if hit.is_empty():
		return 0.0
	return hit.position.y


func _ray_down(space: PhysicsDirectSpaceState3D, from: Vector3, bottom: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, Vector3(from.x, bottom, from.z))
	var hit := space.intersect_ray(q)
	# Skip moving bodies (player, bots): look again underneath them.
	var guard := 0
	while not hit.is_empty() and hit.collider is CharacterBody3D and guard < 4:
		var ex: Array[RID] = q.exclude
		ex.append(hit.rid)
		q.exclude = ex
		hit = space.intersect_ray(q)
		guard += 1
	return hit


func _sample(space: PhysicsDirectSpaceState3D, x: float, z: float) -> void:
	var hit := _ray_down(space, Vector3(x, Tuning.BOT_NAV_RAY_TOP, z), Tuning.BOT_NAV_RAY_BOTTOM)
	if hit.is_empty() or hit.normal.y < Tuning.BOT_NAV_MIN_NORMAL_Y:
		return
	var p: Vector3 = hit.position
	if not _is_clear(space, p):
		return
	var h := p.y - _ground_y
	var kind := "floor"
	if h > Tuning.BOT_NAV_LEDGE_MIN and h <= Tuning.MANTLE_HIGH + 0.05:
		kind = "ledge"
	_add_marker(p, kind)


func _is_clear(space: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _capsule
	# Lift slightly so the capsule does not touch the floor it stands on.
	q.transform = Transform3D(Basis(), p + Vector3.UP * (Tuning.BOT_NAV_CLEARANCE * 0.5 + 0.06))
	for r in space.intersect_shape(q, 4):
		if not (r.collider is CharacterBody3D):
			return false
	return true


func _add_marker(p: Vector3, kind: String) -> void:
	var m := Marker3D.new()
	m.name = "WP_%d" % _count
	m.set_meta("kind", kind)
	m.add_to_group("bot_waypoint")
	add_child(m)
	m.global_position = p
	_count += 1
