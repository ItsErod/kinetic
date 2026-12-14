extends Control
## KINETIC wrist tablet page: a top-down hub map drawn in code with the player arrow and objective markers.
## Wiring: add as a child of the wrist tablet's SubViewport root (512 x 320), or let tablet_pages.gd host it.
## It joins group "tablet_pages". North (up on the map) is world -Z, east (right) is world +X.
## What it draws, each from a group so no other script has to exist:
##   "player"                     arrow at the player's position, pointing where it faces
##   "objectives", "map_markers"  diamond markers; meta "map_color" (Color) and "map_label" (String) are optional,
##                                otherwise a meta "team" of "red" or "blue" picks the color
##   "spawn_red", "spawn_blue"    small team squares        "player_spawn"  small white square
##   "range_bots"                 grey dots (skipped while meta "dead" is true)
##   "map_geometry"               outlines of BoxShape3D collision shapes under these nodes
##   "ping_system"                the player's team pings through pings_for_team(team)
## With nothing in "map_geometry" it draws a sketch of the graybox hub (red side west, blue side east,
## parkour lane north, range lane south) sized by world_min and world_max.
## Page contract: page_title, refresh(), handle_action("up" zoom in, "down" zoom out, "left"/"right" follow).

const PAGE_SIZE := Vector2(512, 320)
const CYAN := Color(0.3, 0.9, 1.0)
const DIM := Color(0.3, 0.9, 1.0, 0.35)
const RED := Color("#ff2a3a")
const BLUE := Color("#2a7bff")
const OBJECTIVE := Color(1.0, 0.85, 0.2)
const MAP_RECT := Rect2(128, 50, 256, 256)
const ZOOMS: Array[float] = [1.0, 2.0, 4.0]

var page_title := "MAP"
var active := false
## Hub bounds on the XZ plane (x, z). The graybox hub is 120 m square around the origin.
@export var world_min := Vector2(-60, -60)
@export var world_max := Vector2(60, 60)
## Seconds between redraws while visible.
@export var redraw_interval := 0.1

var zoom_index := 0
## When true (and zoomed in) the map centers on the player.
var follow_player := true

var _redraw_timer := 0.0


func _init() -> void:
	add_to_group("tablet_pages")
	size = PAGE_SIZE
	clip_contents = true


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_redraw_timer += delta
	if _redraw_timer >= redraw_interval:
		_redraw_timer = 0.0
		queue_redraw()


func refresh() -> void:
	queue_redraw()


func zoom() -> float:
	return ZOOMS[zoom_index]


func handle_action(action: String) -> bool:
	match action:
		"up":
			zoom_index = mini(zoom_index + 1, ZOOMS.size() - 1)
		"down":
			zoom_index = maxi(zoom_index - 1, 0)
		"left", "right", "accept":
			follow_player = not follow_player
		_:
			return false
	queue_redraw()
	return true


## World XZ point at the center of the map view.
func view_center() -> Vector2:
	var center := (world_min + world_max) * 0.5
	var p := _player()
	if follow_player and zoom_index > 0 and p != null:
		center = Vector2(p.global_position.x, p.global_position.z)
	return center


## Meters of world shown across the map square.
func view_span() -> float:
	return maxf(world_max.x - world_min.x, world_max.y - world_min.y) / zoom()


## Maps a world position to a point inside MAP_RECT (may land outside it when off the view).
func world_to_map(world: Vector3) -> Vector2:
	var c := view_center()
	var span := view_span()
	var rel := Vector2(world.x - c.x, world.z - c.y) / span
	return MAP_RECT.get_center() + rel * MAP_RECT.size


## Heading of a node on the map, in radians, 0 meaning north (-Z), growing clockwise.
static func heading_of(node: Node3D) -> float:
	var fwd := -node.global_transform.basis.z
	return atan2(fwd.x, -fwd.z)


## Every marker node the map would draw for objectives, as [node, color, label].
func objective_markers() -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	var seen: Dictionary = {}
	for g in ["objectives", "map_markers"]:
		for n in get_tree().get_nodes_in_group(g):
			if n is Node3D and not seen.has(n):
				seen[n] = true
				out.append([n, _marker_color(n), str(n.get_meta("map_label", ""))])
	return out


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, PAGE_SIZE), Color(0.02, 0.05, 0.09))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(20, 34), "KINETIC // " + page_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, CYAN)
	draw_string(font, Vector2(400, 80), "x%d" % int(zoom()), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, DIM)
	draw_string(font, Vector2(400, 104), "FOLLOW" if follow_player else "FIXED", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, DIM)
	draw_string(font, Vector2(20, 304), "UP/DOWN zoom   L/R follow", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, DIM)
	draw_rect(MAP_RECT, Color(0.01, 0.03, 0.06))
	_draw_grid()
	var geometry := get_tree().get_nodes_in_group("map_geometry") if is_inside_tree() else []
	if geometry.is_empty():
		_draw_hub_sketch(font)
	else:
		for n in geometry:
			_draw_geometry(n)
	_draw_points("spawn_red", RED, 3.0)
	_draw_points("spawn_blue", BLUE, 3.0)
	_draw_points("player_spawn", Color(1, 1, 1, 0.8), 3.0)
	_draw_bots()
	_draw_pings()
	for m in objective_markers():
		_draw_diamond(world_to_map((m[0] as Node3D).global_position), 6.0, m[1])
		if m[2] != "":
			var p := world_to_map((m[0] as Node3D).global_position)
			if MAP_RECT.has_point(p):
				draw_string(font, p + Vector2(8, -6), m[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, m[1])
	_draw_player()
	draw_rect(MAP_RECT, CYAN, false, 2.0)
	draw_string(font, MAP_RECT.position + Vector2(MAP_RECT.size.x * 0.5 - 4, -4), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, CYAN)


func _draw_grid() -> void:
	var step := 10.0
	var lo := world_min
	var hi := world_max
	var x := ceilf(lo.x / step) * step
	while x <= hi.x:
		_line_clipped(world_to_map(Vector3(x, 0, lo.y)), world_to_map(Vector3(x, 0, hi.y)), Color(0.3, 0.9, 1.0, 0.07))
		x += step
	var z := ceilf(lo.y / step) * step
	while z <= hi.y:
		_line_clipped(world_to_map(Vector3(lo.x, 0, z)), world_to_map(Vector3(hi.x, 0, z)), Color(0.3, 0.9, 1.0, 0.07))
		z += step


func _draw_hub_sketch(font: Font) -> void:
	var a := world_to_map(Vector3(world_min.x, 0, world_min.y))
	var b := world_to_map(Vector3(world_max.x, 0, world_max.y))
	_rect_clipped(Rect2(a, b - a), DIM)
	_line_clipped(world_to_map(Vector3(world_min.x, 0, -40)), world_to_map(Vector3(world_min.x, 0, 40)), RED, 3.0)
	_line_clipped(world_to_map(Vector3(world_max.x, 0, -40)), world_to_map(Vector3(world_max.x, 0, 40)), BLUE, 3.0)
	var w := (world_max.x - world_min.x) * 0.2
	var lane_n := world_to_map(Vector3(-w * 0.5, 0, world_min.y + 5))
	var lane_n2 := world_to_map(Vector3(w * 0.5, 0, -5))
	_rect_clipped(Rect2(lane_n, lane_n2 - lane_n), DIM)
	var lane_s := world_to_map(Vector3(-w * 0.5, 0, 5))
	var lane_s2 := world_to_map(Vector3(w * 0.5, 0, world_max.y - 5))
	_rect_clipped(Rect2(lane_s, lane_s2 - lane_s), DIM)
	if zoom_index == 0:
		draw_string(font, (lane_n + lane_n2) * 0.5 + Vector2(-26, 4), "PARKOUR", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)
		draw_string(font, (lane_s + lane_s2) * 0.5 + Vector2(-20, 4), "RANGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, DIM)


func _draw_geometry(n: Node) -> void:
	for c in n.find_children("*", "CollisionShape3D", true, false):
		var cs := c as CollisionShape3D
		if not (cs.shape is BoxShape3D):
			continue
		var half := (cs.shape as BoxShape3D).size * 0.5
		var t := cs.global_transform
		var pts: PackedVector2Array = []
		for corner in [Vector3(-half.x, 0, -half.z), Vector3(half.x, 0, -half.z), Vector3(half.x, 0, half.z), Vector3(-half.x, 0, half.z)]:
			pts.append(world_to_map(t * corner))
		for i in 4:
			_line_clipped(pts[i], pts[(i + 1) % 4], DIM)


func _draw_points(group: String, color: Color, half: float) -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group(group):
		if n is Node3D:
			var p := world_to_map((n as Node3D).global_position)
			if MAP_RECT.has_point(p):
				draw_rect(Rect2(p - Vector2(half, half), Vector2(half, half) * 2.0), color)


func _draw_bots() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("range_bots"):
		if n is Node3D and not bool(n.get_meta("dead", false)):
			var p := world_to_map((n as Node3D).global_position)
			if MAP_RECT.has_point(p):
				draw_circle(p, 3.0, Color(0.75, 0.75, 0.8))


func _draw_pings() -> void:
	var ps := _group_node("ping_system")
	var p := _player()
	if ps == null or p == null or not ps.has_method("pings_for_team"):
		return
	var team := str(p.get_meta("team", ""))
	for marker in ps.call("pings_for_team", team):
		if marker is Node3D and is_instance_valid(marker):
			var mp := world_to_map((marker as Node3D).global_position)
			if MAP_RECT.has_point(mp):
				draw_arc(mp, 5.0, 0.0, TAU, 16, OBJECTIVE, 2.0)


func _draw_player() -> void:
	var p := _player()
	if p == null:
		return
	var pos := world_to_map(p.global_position)
	pos = pos.clamp(MAP_RECT.position, MAP_RECT.end)
	var h := heading_of(p)
	var tip := pos + Vector2(sin(h), -cos(h)) * 9.0
	var left := pos + Vector2(sin(h - 2.5), -cos(h - 2.5)) * 6.0
	var right := pos + Vector2(sin(h + 2.5), -cos(h + 2.5)) * 6.0
	var color := _team_color(str(p.get_meta("team", "")), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([tip, right, pos, left]), color)


func _draw_diamond(p: Vector2, r: float, color: Color) -> void:
	if not MAP_RECT.has_point(p):
		p = p.clamp(MAP_RECT.position, MAP_RECT.end)
		r *= 0.7
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), color)


func _line_clipped(a: Vector2, b: Vector2, color: Color, width: float = 1.0) -> void:
	var r := MAP_RECT
	if (a.x < r.position.x and b.x < r.position.x) or (a.x > r.end.x and b.x > r.end.x):
		return
	if (a.y < r.position.y and b.y < r.position.y) or (a.y > r.end.y and b.y > r.end.y):
		return
	draw_line(a.clamp(r.position, r.end), b.clamp(r.position, r.end), color, width)


func _rect_clipped(rect: Rect2, color: Color) -> void:
	var r := rect.abs().intersection(MAP_RECT)
	if r.has_area():
		draw_rect(r, color, false, 1.0)


func _marker_color(n: Node) -> Color:
	if n.has_meta("map_color") and n.get_meta("map_color") is Color:
		return n.get_meta("map_color")
	return _team_color(str(n.get_meta("team", "")), OBJECTIVE)


static func _team_color(team: String, fallback: Color) -> Color:
	if team == "red":
		return RED
	if team == "blue":
		return BLUE
	return fallback


func _player() -> Node3D:
	return _group_node("player") as Node3D


func _group_node(group: String) -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(group)


func _unhandled_input(event: InputEvent) -> void:
	if not active or not is_visible_in_tree():
		return
	for pair in [["ui_up", "up"], ["ui_down", "down"], ["ui_left", "left"], ["ui_right", "right"]]:
		if InputMap.has_action(pair[0]) and event.is_action_pressed(pair[0]):
			handle_action(pair[1])
			get_viewport().set_input_as_handled()
			return
