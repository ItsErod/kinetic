## Child of a Node3D in the scene; add to group "bot_pathfinding_debug_viewer" if you want it found by other systems.
extends Node3D

@export var route_color: Color = Color(1.0, 0.25, 0.2)
@export var route_thickness: float = 1.0

signal route_updated

var _lines: Array[Line2D] = []
var _last_points: Array[Vector3] = []
var _last_bot: Node3D = null
var _last_frame: int = -1

func _ready() -> void:
	add_to_group("bot_pathfinding_debug_viewer")
	_lines.clear()
	_last_points.clear()
	_last_bot = null
	_last_frame = -1

func _process(_delta: float) -> void:
	var frame := get_tree().get_frame()
	if frame == _last_frame:
		return
	_last_frame = frame
	_refresh()

func _refresh() -> void:
	var bots := get_tree().get_nodes_in_group("bots")
	var bot: Node3D = null
	for b in bots:
		if b is Node3D:
			bot = b
			break
	if bot == null:
		bot = get_tree().get_first_node_in_group("player")
	if bot == null:
		return
	if bot != _last_bot:
		_last_bot = bot
		_last_points.clear()
		_rebuild_lines()
	var pts: Array[Vector3] = []
	if bot.has_method("get_path_points"):
		var raw = bot.get_path_points()
		if raw is Array:
			for p in raw:
				if p is Vector3:
					pts.append(p)
				elif p is Vector2:
					pts.append(Vector3(p.x, 0.0, p.y))
	elif bot.has_method("get_path"):
		var raw = bot.get_path()
		if raw is Array:
			for p in raw:
				if p is Vector3:
					pts.append(p)
				elif p is Vector2:
					pts.append(Vector3(p.x, 0.0, p.y))
	if pts.is_empty():
		return
	if pts == _last_points:
		return
	_last_points = pts
	_update_lines(pts)
	route_updated.emit(pts)

func _rebuild_lines() -> void:
	for l in _lines:
		if is_instance_valid(l):
			l.queue_free()
	_lines.clear()
	var count := int(clamp(route_thickness, 1.0, 8.0))
	for i in count:
		var l := Line2D.new()
		l.width = 1.0
		l.default_color = route_color
		l.z_index = 100
		add_child(l)
		_lines.append(l)

func _update_lines(pts: Array[Vector3]) -> void:
	if _lines.is_empty():
		_rebuild_lines()
	var count := _lines.size()
	for i in count:
		var l: Line2D = _lines[i]
		l.width = route_thickness / float(count)
		l.default_color = route_color
		l.points.clear()
		for p in pts:
			l.points.append(Vector2(p.x, -p.z))

func set_route_color(c: Color) -> void:
	route_color = c
	for l in _lines:
		l.default_color = c

func set_route_thickness(t: float) -> void:
	route_thickness = t
	_rebuild_lines()
	if not _last_points.is_empty():
		_update_lines(_last_points)

func clear_route() -> void:
	_last_points.clear()
	for l in _lines:
		l.points.clear()
	route_updated.emit([])
