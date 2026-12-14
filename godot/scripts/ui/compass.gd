extends CanvasLayer
## Child of root. Group "compass". Draws a top-center bearing strip.

var _strip: Control
var _labels: Array[Label] = []
var _ticks: Array[Label] = []
var _diamonds: Array[Label] = []
var _triangles: Array[Label] = []
var _cam: Node3D = null
var _player: Node3D = null

const CARDINALS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const W := 500.0
const H := 44.0
const PX_PER_DEG := 2.0

func _ready() -> void:
	layer = 18
	add_to_group("compass")
	_strip = Control.new()
	_strip.size = Vector2(W, H)
	_strip.position = Vector2(get_viewport().get_visible_rect().size.x * 0.5 - W * 0.5, 8.0)
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_strip)
	_strip.draw.connect(_draw_strip)
	for i in range(8):
		var l := Label.new()
		l.text = CARDINALS[i]
		l.add_theme_font_size_override("font_size", 11)
		l.add_theme_color_override("font_color", Color(0.92, 0.92, 0.9, 1.0))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_strip.add_child(l)
		_labels.append(l)
	for i in range(24):
		var t := Label.new()
		t.text = "|"
		t.add_theme_font_size_override("font_size", 8)
		t.add_theme_color_override("font_color", Color(0.55, 0.55, 0.55, 0.8))
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_strip.add_child(t)
		_ticks.append(t)
	for i in range(16):
		var d := Label.new()
		d.text = "◆"
		d.add_theme_font_size_override("font_size", 10)
		d.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3, 1.0))
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.visible = false
		_strip.add_child(d)
		_diamonds.append(d)
	for i in range(8):
		var tr := Label.new()
		tr.text = "▲"
		tr.add_theme_font_size_override("font_size", 10)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.visible = false
		_strip.add_child(tr)
		_triangles.append(tr)
	_cam = get_tree().get_first_node_in_group("player_camera")
	_player = get_tree().get_first_node_in_group("player")

func _process(_delta: float) -> void:
	if _cam == null:
		_cam = get_tree().get_first_node_in_group("player_camera")
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
	if _cam == null or _player == null:
		return
	var yaw := _cam.global_rotation.y
	var cam_pos := _cam.global_position
	var vp_w := get_viewport().get_visible_rect().size.x
	_strip.position.x = vp_w * 0.5 - W * 0.5
	for i in range(8):
		var card_deg := float(i) * 45.0
		var rel := _wrap180(card_deg - yaw * 180.0 / PI)
		if absf(rel) <= 90.0:
			_labels[i].visible = true
			_labels[i].position = Vector2(W * 0.5 + rel * PX_PER_DEG - 8.0, 14.0)
		else:
			_labels[i].visible = false
	for i in range(24):
		var tick_deg := float(i) * 15.0
		var rel := _wrap180(tick_deg - yaw * 180.0 / PI)
		if absf(rel) <= 90.0:
			_ticks[i].visible = true
			_ticks[i].position = Vector2(W * 0.5 + rel * PX_PER_DEG - 2.0, 2.0)
		else:
			_ticks[i].visible = false
	_place_markers("objective", 0, 16, cam_pos, yaw)
	_place_markers("spawn_red", 16, 24, cam_pos, yaw)
	_place_markers("spawn_blue", 24, 32, cam_pos, yaw)

func _place_markers(group_name: String, start: int, end: int, cam_pos: Vector3, yaw: float) -> void:
	var nodes := get_tree().get_nodes_in_group(group_name)
	for i in range(start, end):
		if i - start < nodes.size():
			var n: Node3D = nodes[i - start]
			var rel := _wrap180(bearing_to(n.global_position) - yaw * 180.0 / PI)
			if absf(rel) <= 90.0:
				_triangles[i].visible = true
				_triangles[i].position = Vector2(W * 0.5 + rel * PX_PER_DEG - 4.0, 28.0)
			else:
				_triangles[i].visible = false
		else:
			_triangles[i].visible = false

func bearing_to(p: Vector3) -> float:
	if _player == null:
		return 0.0
	var d := p - _player.global_position
	var deg := rad_to_deg(atan2(d.x, -d.z))
	if deg < 0.0:
		deg += 360.0
	return deg

func _wrap180(a: float) -> float:
	while a > 180.0:
		a -= 360.0
	while a < -180.0:
		a += 360.0
	return a

func _draw_strip() -> void:
	_strip.draw_rect(Rect2(0, 0, W, H), Color(0.06, 0.07, 0.09, 0.85))
	_strip.draw_line(Vector2(0, H - 1), Vector2(W, H - 1), Color(0.4, 0.4, 0.4, 0.6), 1.0)
