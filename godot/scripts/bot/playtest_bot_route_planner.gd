extends Node
## KINETIC playtest bot route planner (G965). Builds and walks a list of waypoints for the playtest bot. Routes come
## from named route types ("loop", "patrol" back and forth, "sweep" visiting every point once) and from markers: any
## Node3D in the group "playtest_waypoint" (sorted by name) when no points are given. No input actions are added;
## the bot or a test calls advance() when it reaches the current point. Headless safe.

signal route_changed(route_type: String, points: PackedVector3Array)
signal waypoint_changed(index: int, point: Vector3)
signal route_finished(route_type: String)

const ROUTE_TYPES := ["loop", "patrol", "sweep"]

@export var route_type: String = "loop"
@export var reach_radius: float = 1.0
@export var points: PackedVector3Array = PackedVector3Array()

var index: int = 0
var _dir: int = 1
var _done: bool = false


func _ready() -> void:
	add_to_group("playtest_route_planner")
	if points.is_empty():
		gather_markers()


## Reads every Node3D in group "playtest_waypoint", sorted by name. Returns the number of points.
func gather_markers() -> int:
	if not is_inside_tree():
		return 0
	var marks: Array = get_tree().get_nodes_in_group("playtest_waypoint").filter(func(n): return n is Node3D)
	marks.sort_custom(func(a, b): return String(a.name) < String(b.name))
	var p := PackedVector3Array()
	for m in marks:
		p.append((m as Node3D).global_position)
	set_route(route_type, p)
	return p.size()


func set_route(kind: String, new_points: PackedVector3Array) -> void:
	route_type = kind if kind in ROUTE_TYPES else "loop"
	points = new_points
	index = 0
	_dir = 1
	_done = false
	route_changed.emit(route_type, points)
	if not points.is_empty():
		waypoint_changed.emit(index, points[index])


func current() -> Vector3:
	return points[index] if index >= 0 and index < points.size() else Vector3.ZERO


func is_finished() -> bool:
	return _done


## True when pos is within reach_radius of the current point (flat distance, height ignored).
func reached(pos: Vector3) -> bool:
	if points.is_empty():
		return false
	var c := current()
	return Vector2(pos.x - c.x, pos.z - c.z).length() <= reach_radius


## Moves to the next point by the route type. Returns the new index (-1 when a sweep has finished).
func advance() -> int:
	if points.is_empty() or _done:
		return -1
	var n := points.size()
	match route_type:
		"patrol":
			if n > 1:
				if index + _dir < 0 or index + _dir >= n:
					_dir = -_dir
				index += _dir
		"sweep":
			if index + 1 >= n:
				_done = true
				route_finished.emit(route_type)
				return -1
			index += 1
		_:
			index = (index + 1) % n
	waypoint_changed.emit(index, points[index])
	return index


## Advances while pos is at the current point. Call every frame from the bot.
func update(pos: Vector3) -> void:
	if reached(pos):
		advance()
