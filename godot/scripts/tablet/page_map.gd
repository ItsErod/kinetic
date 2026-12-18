extends Control
## KINETIC wrist tablet page: a top-down hub map drawn in code with the player arrow and objective markers.
## Wiring: page_registry.gd registers it with the tablet UI (tablet_ui.gd register_page); no PARTS line.
## TABLET PAGE CONTRACT (docs/kb/briefs/tablet.md): fills its parent (1280 x 800 tablet viewport) with anchors,
## fills_viewport is true, and lays the map square and the legend out from its own size. It joins group "tablet_pages".
## North (up on the map) is world -Z, east (right) is world +X. Mouse: the wheel zooms, a left click toggles follow.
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
## Page contract: page_title, refresh(), handle_action("up" zoom in, "down" zoom out, "left", "right" and "accept"
## follow, "back" returns false so the host goes back a page), on_shown, on_hidden.

## Tablet palette and font sizes (TABLET PAGE CONTRACT); team colours on the map stay the game's team colours.
const BG := Color(0.02, 0.04, 0.07)
const PANEL := Color(0.06, 0.08, 0.11, 0.9)
const TEXT := Color(0.92, 0.94, 0.96)
const MUTED := Color(0.55, 0.6, 0.66)
const CYAN := Color(0.3, 0.9, 1.0)
const AMBER := Color(1.0, 0.75, 0.2)
const DIM := Color(0.3, 0.9, 1.0, 0.35)
const RED := Color("#ff2a3a")
const BLUE := Color("#2a7bff")
const OBJECTIVE := AMBER
const FONT_TITLE := 40
const FONT_HEADING := 28
const FONT_BODY := 22
const FONT_SMALL := 18
## Layout used before the page has a size (the 1280 x 800 tablet viewport).
const DEFAULT_SIZE := Vector2(1280, 800)
const MARGIN := 40.0
const TOP := 104.0
const BOTTOM := 56.0
const ZOOMS: Array[float] = [1.0, 2.0, 4.0]

var page_title := "MAP"
var fills_viewport := true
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
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func on_shown(_args: Dictionary = {}) -> void:
	queue_redraw()


func on_hidden() -> void:
	active = false


## The map square: left of the legend, as tall as the page allows.
func map_rect() -> Rect2:
	var sz := size if size.x > 1.0 and size.y > 1.0 else DEFAULT_SIZE
	var side := maxf(minf(sz.y - TOP - BOTTOM, sz.x * 0.62), 64.0)
	return Rect2(Vector2(MARGIN, TOP), Vector2(side, side))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				handle_action("up")
			MOUSE_BUTTON_WHEEL_DOWN:
				handle_action("down")
			MOUSE_BUTTON_LEFT:
				handle_action("accept")
			_:
				return
		accept_event()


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


## Maps a world position to a point inside map_rect() (may land outside it when off the view).
func world_to_map(world: Vector3) -> Vector2:
	var c := view_center()
	var span := view_span()
	var rel := Vector2(world.x - c.x, world.z - c.y) / span
	return map_rect().get_center() + rel * map_rect().size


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
	var sz := size if size.x > 1.0 and size.y > 1.0 else DEFAULT_SIZE
	var mr := map_rect()
	draw_rect(Rect2(Vector2.ZERO, sz), BG)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(MARGIN, 64), page_title, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_TITLE, TEXT)
	draw_rect(Rect2(MARGIN, 80, (sz.x - MARGIN * 2.0) * 0.5, 3), RED)
	draw_rect(Rect2(MARGIN + (sz.x - MARGIN * 2.0) * 0.5, 80, (sz.x - MARGIN * 2.0) * 0.5, 3), BLUE)
	var lx := mr.end.x + MARGIN
	var lw := sz.x - MARGIN - lx
	if lw > 120.0:
		draw_rect(Rect2(lx, mr.position.y, lw, mr.size.y), PANEL)
		var y := mr.position.y + 44
		draw_string(font, Vector2(lx + 20, y), "VIEW", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_HEADING, MUTED)
		y += 40
		draw_string(font, Vector2(lx + 20, y), "ZOOM  x%d" % int(zoom()), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_BODY, TEXT)
		y += 34
		draw_string(font, Vector2(lx + 20, y), "FOLLOW" if follow_player else "FIXED", HORIZONTAL_ALIGNMENT_LEFT, -1,
			FONT_BODY, CYAN if follow_player else MUTED)
		y += 56
		draw_string(font, Vector2(lx + 20, y), "LEGEND", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_HEADING, MUTED)
		for item in [[RED, "RED SIDE, WEST"], [BLUE, "BLUE SIDE, EAST"], [OBJECTIVE, "OBJECTIVES AND PINGS"],
				[Color(0.75, 0.75, 0.8), "RANGE BOTS"], [TEXT, "YOU"]]:
			y += 36
			draw_rect(Rect2(lx + 20, y - 14, 14, 14), item[0])
			draw_string(font, Vector2(lx + 46, y), str(item[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SMALL, TEXT)
	draw_string(font, Vector2(MARGIN, sz.y - 20), "UP DOWN zoom    LEFT RIGHT follow    BACK return    wheel zoom, click follow",
		HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SMALL, MUTED)
	draw_rect(map_rect(), Color(0.01, 0.03, 0.06))
	_draw_grid()
	var geometry := get_tree().get_nodes_in_group("map_geometry") if is_inside_tree() else []
	if geometry.is_empty():
		_draw_hub_sketch(font)
	else:
		for n in geometry:
			_draw_geometry(n)
	_draw_points("spawn_red", RED, 5.0)
	_draw_points("spawn_blue", BLUE, 5.0)
	_draw_points("player_spawn", Color(1, 1, 1, 0.8), 5.0)
	_draw_bots()
	_draw_pings()
	for m in objective_markers():
		_draw_diamond(world_to_map((m[0] as Node3D).global_position), 10.0, m[1])
		if m[2] != "":
			var p := world_to_map((m[0] as Node3D).global_position)
			if map_rect().has_point(p):
				draw_string(font, p + Vector2(12, -8), m[2], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SMALL, m[1])
	_draw_player()
	draw_rect(map_rect(), CYAN, false, 2.0)
	draw_string(font, map_rect().position + Vector2(map_rect().size.x * 0.5 - 4, -4), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SMALL, CYAN)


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
		draw_string(font, (lane_n + lane_n2) * 0.5 + Vector2(-40, 6), "PARKOUR", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SMALL, DIM)
		draw_string(font, (lane_s + lane_s2) * 0.5 + Vector2(-30, 6), "RANGE", HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SMALL, DIM)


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
			if map_rect().has_point(p):
				draw_rect(Rect2(p - Vector2(half, half), Vector2(half, half) * 2.0), color)


func _draw_bots() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("range_bots"):
		if n is Node3D and not bool(n.get_meta("dead", false)):
			var p := world_to_map((n as Node3D).global_position)
			if map_rect().has_point(p):
				draw_circle(p, 5.0, Color(0.75, 0.75, 0.8))


func _draw_pings() -> void:
	var ps := _group_node("ping_system")
	var p := _player()
	if ps == null or p == null or not ps.has_method("pings_for_team"):
		return
	var team := str(p.get_meta("team", ""))
	for marker in ps.call("pings_for_team", team):
		if marker is Node3D and is_instance_valid(marker):
			var mp := world_to_map((marker as Node3D).global_position)
			if map_rect().has_point(mp):
				draw_arc(mp, 9.0, 0.0, TAU, 20, OBJECTIVE, 3.0)


func _draw_player() -> void:
	var p := _player()
	if p == null:
		return
	var pos := world_to_map(p.global_position)
	pos = pos.clamp(map_rect().position, map_rect().end)
	var h := heading_of(p)
	var tip := pos + Vector2(sin(h), -cos(h)) * 15.0
	var left := pos + Vector2(sin(h - 2.5), -cos(h - 2.5)) * 10.0
	var right := pos + Vector2(sin(h + 2.5), -cos(h + 2.5)) * 10.0
	var color := _team_color(str(p.get_meta("team", "")), Color.WHITE)
	draw_colored_polygon(PackedVector2Array([tip, right, pos, left]), color)


func _draw_diamond(p: Vector2, r: float, color: Color) -> void:
	if not map_rect().has_point(p):
		p = p.clamp(map_rect().position, map_rect().end)
		r *= 0.7
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), color)


func _line_clipped(a: Vector2, b: Vector2, color: Color, width: float = 1.0) -> void:
	var r := map_rect()
	if (a.x < r.position.x and b.x < r.position.x) or (a.x > r.end.x and b.x > r.end.x):
		return
	if (a.y < r.position.y and b.y < r.position.y) or (a.y > r.end.y and b.y > r.end.y):
		return
	draw_line(a.clamp(r.position, r.end), b.clamp(r.position, r.end), color, width)


func _rect_clipped(rect: Rect2, color: Color) -> void:
	var r := rect.abs().intersection(map_rect())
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
