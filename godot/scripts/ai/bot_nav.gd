extends Node3D
## KINETIC bot navigation without NavMesh baking: a waypoint graph (AStar3D) plus cover picking, made to drive
## range_bot.gd through its set_patrol_path(path, snap) call.
## Wiring: add as a child of the firing range or main (no autoload needed). It joins group "bot_nav".
## Waypoints are Node3D in group "bot_waypoints"; cover spots are Node3D in group "bot_cover" (they are
## waypoints too). A cover node's -Z axis points at the wall it hides behind. Waypoints closer than
## link_distance are linked; with check_line_of_sight on, links blocked by collision geometry are skipped.
## Waypoints can also be added in code with add_waypoint(). Call rebuild() after adding nodes later.
## Driving bots: drive(bot) makes this node pick routes for that bot. It wanders between waypoints and, after the
## bot is damaged, runs to the best cover from the threat (the "player" group node, else the hit position).

signal route_assigned(bot: Node3D, points: PackedVector3Array)
signal cover_chosen(bot: Node3D, cover_position: Vector3)

## Waypoints within this distance (meters) get linked.
@export var link_distance := 12.0
## Skip links and cover that collision geometry blocks. Needs physics bodies in the world.
@export var check_line_of_sight := true
## Collision mask used for line of sight rays.
@export_flags_3d_physics var sight_mask := 1
## Eye height used for line of sight rays.
@export var eye_height := 1.2
## Cover closer than this to the threat is not picked.
@export var min_threat_distance := 6.0
## A driven bot picks a new route when this close to the end of its current one.
@export var arrive_distance := 1.2
## Seconds a driven bot stays in cover before wandering again.
@export var cover_hold_time := 3.0
@export var rng_seed := 0

var astar := AStar3D.new()
var _cover_ids: Dictionary = {}       # point id -> cover forward (Vector3, toward the wall) or Vector3.ZERO
var _next_id := 0
var _driven: Dictionary = {}          # bot -> state Dictionary
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	add_to_group("bot_nav")


func _ready() -> void:
	_rng.seed = rng_seed if rng_seed != 0 else randi()
	rebuild()


## Clears the graph and reads every node in groups "bot_waypoints" and "bot_cover" again.
func rebuild() -> void:
	astar.clear()
	_cover_ids.clear()
	_next_id = 0
	if not is_inside_tree():
		return
	var seen: Dictionary = {}
	for n in get_tree().get_nodes_in_group("bot_cover"):
		if n is Node3D and not seen.has(n):
			seen[n] = true
			add_waypoint((n as Node3D).global_position, true, -(n as Node3D).global_transform.basis.z, false)
	for n in get_tree().get_nodes_in_group("bot_waypoints"):
		if n is Node3D and not seen.has(n):
			seen[n] = true
			add_waypoint((n as Node3D).global_position, false, Vector3.ZERO, false)
	link_all()


## Adds a waypoint and returns its id. cover_forward points from the cover spot toward its wall.
func add_waypoint(pos: Vector3, cover: bool = false, cover_forward: Vector3 = Vector3.ZERO, auto_link: bool = true) -> int:
	var id := _next_id
	_next_id += 1
	astar.add_point(id, pos)
	if cover:
		var f := cover_forward
		f.y = 0.0
		_cover_ids[id] = f.normalized() if f.length() > 0.001 else Vector3.ZERO
	if auto_link:
		_link_point(id)
	return id


func connect_points(a: int, b: int) -> void:
	if astar.has_point(a) and astar.has_point(b) and a != b:
		astar.connect_points(a, b)


## Links every pair of waypoints within link_distance (and line of sight when enabled).
func link_all() -> void:
	for id in astar.get_point_ids():
		_link_point(id)


func point_count() -> int:
	return astar.get_point_count()


func cover_count() -> int:
	return _cover_ids.size()


## Route from one world position to another, through the waypoint graph. Starts at from and ends at to.
## Empty when either end has no reachable waypoint.
func find_route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	if astar.get_point_count() == 0:
		return out
	var a := astar.get_closest_point(from)
	var b := astar.get_closest_point(to)
	var mid := astar.get_point_path(a, b)
	if mid.is_empty():
		return out
	out.append(from)
	for p in mid:
		if out[out.size() - 1].distance_to(p) > 0.05:
			out.append(p)
	if out[out.size() - 1].distance_to(to) > 0.05:
		out.append(to)
	return out


## Length in meters of a route.
static func route_length(points: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total


## True when a cover spot hides someone standing there from the threat.
func is_cover_safe(id: int, threat_pos: Vector3) -> bool:
	if not _cover_ids.has(id):
		return false
	var spot := astar.get_point_position(id)
	if spot.distance_to(threat_pos) < min_threat_distance:
		return false
	var f: Vector3 = _cover_ids[id]
	if f != Vector3.ZERO:
		var to_threat := threat_pos - spot
		to_threat.y = 0.0
		if to_threat.length() > 0.001 and f.dot(to_threat.normalized()) > 0.25:
			return true
	if check_line_of_sight and _space() != null:
		return _blocked(spot + Vector3.UP * eye_height, threat_pos + Vector3.UP * eye_height)
	return false


## Best cover for a bot at bot_pos hiding from threat_pos: the safe spot with the shortest route.
## Returns the cover point id, or -1 when no cover is safe.
func pick_cover(bot_pos: Vector3, threat_pos: Vector3) -> int:
	var best := -1
	var best_cost := INF
	for id in _cover_ids:
		if not is_cover_safe(id, threat_pos):
			continue
		var spot := astar.get_point_position(id)
		var route := find_route(bot_pos, spot)
		var cost := route_length(route) if not route.is_empty() else bot_pos.distance_to(spot) * 3.0
		# Lean toward spots further from the threat when routes are close in length.
		cost -= spot.distance_to(threat_pos) * 0.15
		if cost < best_cost:
			best_cost = cost
			best = id
	return best


func cover_position(id: int) -> Vector3:
	return astar.get_point_position(id) if astar.has_point(id) else Vector3.ZERO


## Builds a Path3D (child of this node) through the given points.
func make_path(points: PackedVector3Array) -> Path3D:
	var path := Path3D.new()
	var curve := Curve3D.new()
	for p in points:
		curve.add_point(p - (global_position if is_inside_tree() else Vector3.ZERO))
	path.curve = curve
	add_child(path)
	return path


## Starts driving a bot. Works best with range_bot.gd (it needs set_patrol_path(path, snap)).
func drive(bot: Node3D) -> void:
	if bot == null or _driven.has(bot):
		return
	_driven[bot] = {"path": null, "end": Vector3.ZERO, "mode": "idle", "hold": 0.0, "threat": Vector3.ZERO}
	if bot.has_signal("damaged"):
		bot.connect("damaged", _on_bot_damaged)
	if bot.has_signal("respawned"):
		bot.connect("respawned", _on_bot_respawned)
	bot.tree_exiting.connect(release.bind(bot), CONNECT_ONE_SHOT)


func release(bot: Node3D) -> void:
	if not _driven.has(bot):
		return
	var st: Dictionary = _driven[bot]
	if st["path"] != null and is_instance_valid(st["path"]):
		(st["path"] as Node).queue_free()
	_driven.erase(bot)
	if is_instance_valid(bot):
		if bot.is_connected("damaged", _on_bot_damaged):
			bot.disconnect("damaged", _on_bot_damaged)
		if bot.is_connected("respawned", _on_bot_respawned):
			bot.disconnect("respawned", _on_bot_respawned)


func driven_bots() -> Array:
	return _driven.keys()


## Current mode of a driven bot: "idle", "wander", "cover" or "hold".
func mode_of(bot: Node3D) -> String:
	return str(_driven.get(bot, {}).get("mode", ""))


## Sends a driven bot to a world position. Returns false when no route exists.
func send_to(bot: Node3D, target: Vector3, mode: String = "wander") -> bool:
	if not _driven.has(bot):
		return false
	var route := find_route(bot.global_position, target)
	if route.size() < 2:
		return false
	var st: Dictionary = _driven[bot]
	if st["path"] != null and is_instance_valid(st["path"]):
		(st["path"] as Node).queue_free()
	var path := make_path(route)
	st["path"] = path
	st["end"] = route[route.size() - 1]
	st["mode"] = mode
	if bot.has_method("set_patrol_path"):
		bot.call("set_patrol_path", path, false)
	route_assigned.emit(bot, route)
	return true


func _physics_process(delta: float) -> void:
	tick(delta)


## Updates every driven bot. Public so tests can drive it.
func tick(delta: float) -> void:
	for bot in _driven.keys():
		if not is_instance_valid(bot):
			_driven.erase(bot)
			continue
		var st: Dictionary = _driven[bot]
		if bot.has_method("is_dead") and bool(bot.call("is_dead")):
			continue
		var flat_bot := Vector3(bot.global_position.x, 0, bot.global_position.z)
		var end: Vector3 = st["end"]
		var arrived: bool = st["mode"] != "idle" and flat_bot.distance_to(Vector3(end.x, 0, end.z)) <= arrive_distance
		match str(st["mode"]):
			"idle":
				_wander(bot)
			"wander":
				if arrived:
					_wander(bot)
			"cover":
				if arrived:
					st["mode"] = "hold"
					st["hold"] = cover_hold_time
			"hold":
				st["hold"] = float(st["hold"]) - delta
				if float(st["hold"]) <= 0.0:
					_wander(bot)


func _wander(bot: Node3D) -> void:
	var ids := astar.get_point_ids()
	if ids.size() < 2:
		_driven[bot]["mode"] = "idle"
		return
	var here := astar.get_closest_point(bot.global_position)
	for attempt in 6:
		var pick: int = ids[_rng.randi_range(0, ids.size() - 1)]
		if pick != here and send_to(bot, astar.get_point_position(pick), "wander"):
			return
	_driven[bot]["mode"] = "idle"


func _on_bot_damaged(bot: Node3D, _amount: float, hit_pos: Vector3, _headshot: bool, _health_left: float) -> void:
	if not _driven.has(bot) or str(_driven[bot]["mode"]) in ["cover", "hold"]:
		return
	var threat := hit_pos
	var player := get_tree().get_first_node_in_group("player") if is_inside_tree() else null
	if player is Node3D:
		threat = (player as Node3D).global_position
	_driven[bot]["threat"] = threat
	var id := pick_cover(bot.global_position, threat)
	if id >= 0 and send_to(bot, cover_position(id), "cover"):
		cover_chosen.emit(bot, cover_position(id))


func _on_bot_respawned(bot: Node3D) -> void:
	if _driven.has(bot):
		_driven[bot]["mode"] = "idle"


func _link_point(id: int) -> void:
	var p := astar.get_point_position(id)
	for other in astar.get_point_ids():
		if other == id or astar.are_points_connected(id, other):
			continue
		var q := astar.get_point_position(other)
		if p.distance_to(q) > link_distance:
			continue
		if check_line_of_sight and _space() != null and _blocked(p + Vector3.UP * 0.5, q + Vector3.UP * 0.5):
			continue
		astar.connect_points(id, other)


func _space() -> PhysicsDirectSpaceState3D:
	if not is_inside_tree():
		return null
	var w := get_world_3d()
	return w.direct_space_state if w != null else null


func _blocked(a: Vector3, b: Vector3) -> bool:
	var space := _space()
	if space == null:
		return false
	var q := PhysicsRayQueryParameters3D.create(a, b, sight_mask)
	var exclude: Array[RID] = []
	for bot in _driven.keys():
		if is_instance_valid(bot) and bot is CollisionObject3D:
			exclude.append((bot as CollisionObject3D).get_rid())
	q.exclude = exclude
	return not space.intersect_ray(q).is_empty()
