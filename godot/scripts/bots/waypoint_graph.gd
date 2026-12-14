extends Node
## Waypoint graph for bots, no navmesh. Collects Marker3D nodes in group "bot_waypoint",
## links neighbours over several physics frames, then emits graph_ready.
## Link types: "walk" (height diff <= step), "mantle" (up to MANTLE_HIGH), "jump" (flat gap).
## Public API: find_path, nearest, random_point, get_link_type, is_ready.

signal graph_ready

const Tuning = preload("res://scripts/tuning.gd")


class WeightedAStar extends AStar3D:
	var link_cost := {}

	func _compute_cost(from_id: int, to_id: int) -> float:
		var d := get_point_position(from_id).distance_to(get_point_position(to_id))
		return d * float(link_cost.get(_key(from_id, to_id), 1.0))

	func _estimate_cost(from_id: int, to_id: int) -> float:
		return get_point_position(from_id).distance_to(get_point_position(to_id))

	static func _key(a: int, b: int) -> int:
		return mini(a, b) * 65536 + maxi(a, b)


var show_debug := false:
	set(v):
		show_debug = v
		_update_debug()

## Link radii. The builder widens them when it samples coarser than the defaults allow.
var link_dist := Tuning.BOT_NAV_LINK_DIST
var jump_dist := Tuning.BOT_NAV_JUMP_DIST

var points := PackedVector3Array()
var kinds := PackedStringArray()
var _astar := WeightedAStar.new()
var _links := {}  # key -> type
var _cells := {}  # Vector2i -> Array of ids
var _link_index := 0
var _linking := false
var _ready_done := false
var _main_component := PackedInt32Array()
var _debug_mesh: MeshInstance3D


func _ready() -> void:
	add_to_group("waypoint_graph")


func is_ready() -> bool:
	return _ready_done


## Collects the group markers (capped at BOT_NAV_MAX_POINTS) and starts linking.
func build_from_group() -> void:
	points.clear()
	kinds.clear()
	_links.clear()
	_cells.clear()
	_astar.clear()
	_astar.link_cost.clear()
	_ready_done = false
	for n in get_tree().get_nodes_in_group("bot_waypoint"):
		if points.size() >= Tuning.BOT_NAV_MAX_POINTS:
			break
		if not (n is Node3D):
			continue
		var p: Vector3 = (n as Node3D).global_position
		var id := points.size()
		points.append(p)
		kinds.append(str(n.get_meta("kind", "floor")))
		_astar.add_point(id, p)
		var cell := _cell_of(p)
		if not _cells.has(cell):
			_cells[cell] = []
		_cells[cell].append(id)
	_link_index = 0
	_linking = true


func _cell_of(p: Vector3) -> Vector2i:
	var s := maxf(jump_dist, link_dist)
	return Vector2i(int(floor(p.x / s)), int(floor(p.z / s)))


func _physics_process(_delta: float) -> void:
	if not _linking:
		return
	var vp := get_viewport()
	if vp == null or vp.world_3d == null:
		return
	var space := vp.world_3d.direct_space_state
	var end := mini(_link_index + Tuning.BOT_NAV_LINK_NODES_PER_FRAME, points.size())
	while _link_index < end:
		_link_node(space, _link_index)
		_link_index += 1
	if _link_index >= points.size():
		_linking = false
		_compute_main_component()
		_ready_done = true
		_update_debug()
		graph_ready.emit()


func _link_node(space: PhysicsDirectSpaceState3D, a: int) -> void:
	var pa := points[a]
	var cell := _cell_of(pa)
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var ids = _cells.get(cell + Vector2i(dx, dz))
			if ids == null:
				continue
			for b in ids:
				if b <= a:
					continue
				var t := _classify(space, pa, points[b])
				if t == "":
					continue
				_links[WeightedAStar._key(a, b)] = t
				if t == "mantle":
					_astar.link_cost[WeightedAStar._key(a, b)] = Tuning.BOT_NAV_MANTLE_COST
				elif t == "jump":
					_astar.link_cost[WeightedAStar._key(a, b)] = Tuning.BOT_NAV_JUMP_COST
				_astar.connect_points(a, b, true)


func _classify(space: PhysicsDirectSpaceState3D, pa: Vector3, pb: Vector3) -> String:
	var flat := Vector2(pb.x - pa.x, pb.z - pa.z).length()
	if flat < 0.01 or flat > maxf(jump_dist, link_dist):
		return ""
	var dh := absf(pb.y - pa.y)
	var chest := Vector3.UP * Tuning.BOT_NAV_CHEST_HEIGHT
	if dh <= Tuning.BOT_NAV_STEP_HEIGHT:
		if not _ray_clear(space, pa + chest, pb + chest):
			return ""
		var mid := (pa + pb) * 0.5
		if _has_floor(space, mid):
			return "walk" if flat <= link_dist else ""
		return "jump" if flat <= jump_dist else ""
	if dh <= Tuning.MANTLE_HIGH and flat <= link_dist:
		# Line of sight from the top point's chest across to above the lower point.
		var hi := pa if pa.y > pb.y else pb
		var lo := pb if pa.y > pb.y else pa
		var over := Vector3(lo.x, hi.y, lo.z) + chest
		if _ray_clear(space, hi + chest, over) and _ray_clear(space, over, lo + chest):
			return "mantle"
	return ""


func _ray_clear(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var hit := space.intersect_ray(q)
	return hit.is_empty() or hit.collider is CharacterBody3D


func _has_floor(space: PhysicsDirectSpaceState3D, mid: Vector3) -> bool:
	var from := mid + Vector3.UP * 0.5
	var to := mid + Vector3.DOWN * Tuning.BOT_NAV_GAP_DEPTH
	var q := PhysicsRayQueryParameters3D.create(from, to)
	return not space.intersect_ray(q).is_empty()


func _compute_main_component() -> void:
	var comp := PackedInt32Array()
	comp.resize(points.size())
	comp.fill(-1)
	var best_id := -1
	var best_size := 0
	var cid := 0
	for s in points.size():
		if comp[s] != -1:
			continue
		var stack := [s]
		comp[s] = cid
		var size := 0
		while not stack.is_empty():
			var n: int = stack.pop_back()
			size += 1
			for m in _astar.get_point_connections(n):
				if comp[m] == -1:
					comp[m] = cid
					stack.append(m)
		if size > best_size:
			best_size = size
			best_id = cid
		cid += 1
	_main_component.clear()
	for i in points.size():
		if comp[i] == best_id:
			_main_component.append(i)


## A star path between the waypoints nearest to from and to. Empty if not ready or unreachable.
func find_path(from: Vector3, to: Vector3) -> PackedVector3Array:
	if not _ready_done:
		return PackedVector3Array()
	var a := nearest(from)
	var b := nearest(to)
	if a < 0 or b < 0:
		return PackedVector3Array()
	return _astar.get_point_path(a, b)


## Index of the waypoint closest to point, or -1 when the graph is empty.
func nearest(point: Vector3) -> int:
	if points.is_empty():
		return -1
	return _astar.get_closest_point(point)


## A random waypoint in the largest connected part of the graph (Vector3.ZERO if empty).
func random_point() -> Vector3:
	if not _main_component.is_empty():
		return points[_main_component[randi() % _main_component.size()]]
	if not points.is_empty():
		return points[randi() % points.size()]
	return Vector3.ZERO


## "walk", "mantle", "jump", or "" when a and b are not linked.
func get_link_type(a: int, b: int) -> String:
	return str(_links.get(WeightedAStar._key(a, b), ""))


func get_point(i: int) -> Vector3:
	return points[i] if i >= 0 and i < points.size() else Vector3.ZERO


func _update_debug() -> void:
	if not is_inside_tree():
		return
	if not show_debug or not _ready_done:
		if _debug_mesh:
			_debug_mesh.visible = false
		return
	if _links.is_empty():
		return
	if _debug_mesh == null:
		_debug_mesh = MeshInstance3D.new()
		_debug_mesh.name = "WaypointDebug"
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.no_depth_test = true
		_debug_mesh.material_override = mat
		add_child(_debug_mesh)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var lift := Vector3.UP * 0.1
	for key in _links:
		var a: int = key / 65536
		var b: int = key % 65536
		var t: String = _links[key]
		var col := Color(0.2, 1, 0.3)
		if t == "mantle":
			col = Color(1, 0.8, 0.1)
		elif t == "jump":
			col = Color(0.2, 0.6, 1)
		im.surface_set_color(col)
		im.surface_add_vertex(points[a] + lift)
		im.surface_set_color(col)
		im.surface_add_vertex(points[b] + lift)
	im.surface_end()
	_debug_mesh.mesh = im
	_debug_mesh.visible = true
