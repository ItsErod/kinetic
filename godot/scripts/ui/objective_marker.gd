## Child of a CanvasLayer (or root). Call set_target(world_pos, label) / clear_target().
extends CanvasLayer

@onready var _viewport: Viewport = get_viewport()
@onready var _cam: Camera3D = get_tree().get_first_node_in_group("player_camera") as Camera3D
@onready var _overlay: Control = _make_overlay()

var _target_pos: Vector3 = Vector3.ZERO
var _label: String = ""
var _has_target: bool = false
var _screen_pos: Vector2 = Vector2.ZERO
var _is_behind: bool = false
var _clamped_pos: Vector2 = Vector2.ZERO
var _arrow_dir: Vector2 = Vector2.ZERO
var _dist_m: float = 0.0
var _visible_now: bool = false

func _ready() -> void:
	layer = 10
	_overlay.draw.connect(_draw_overlay)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.visible = false
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_overlay.grow_vertical = Control.GROW_DIRECTION_BOTH
	_overlay.size = _viewport.get_visible_rect().size
	_overlay.position = Vector2.ZERO
	_overlay.z_index = 100
	add_child(_overlay)
	_overlay.queue_redraw()
	set_process(true)

func set_target(world_pos: Vector3, label: String) -> void:
	_target_pos = world_pos
	_label = label
	_has_target = true
	_overlay.visible = true
	_overlay.queue_redraw()

func clear_target() -> void:
	_has_target = false
	_label = ""
	_target_pos = Vector3.ZERO
	_overlay.visible = false
	_overlay.queue_redraw()

func _process(_delta: float) -> void:
	if not _has_target:
		if _visible_now:
			_visible_now = false
			_overlay.visible = false
			_overlay.queue_redraw()
		return
	if _cam == null:
		_cam = get_tree().get_first_node_in_group("player_camera") as Camera3D
	if _cam == null:
		return
	var vp_size: Vector2 = _viewport.get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return
	_overlay.size = vp_size
	_overlay.position = Vector2.ZERO
	var behind: bool = _cam.is_position_behind(_target_pos)
	var sp: Vector2 = _cam.unproject_position(_target_pos)
	_is_behind = behind
	_screen_pos = sp
	_dist_m = _cam.global_position.distance_to(_target_pos)
	var half_w: float = vp_size.x * 0.5
	var half_h: float = vp_size.y * 0.5
	var margin: float = 16.0
	var in_view: bool = not behind and sp.x >= margin and sp.x <= vp_size.x - margin and sp.y >= margin and sp.y <= vp_size.y - margin
	if in_view:
		_clamped_pos = sp
		_arrow_dir = Vector2.ZERO
	else:
		var dir: Vector2 = (sp - Vector2(half_w, half_h))
		if dir.length_squared() < 1.0:
			dir = Vector2(0.0, -1.0)
		dir = dir.normalized()
		_arrow_dir = dir
		_clamped_pos = Vector2(half_w, half_h) + dir * Vector2(half_w - margin, half_h - margin)
		_clamped_pos.x = clampf(_clamped_pos.x, margin, vp_size.x - margin)
		_clamped_pos.y = clampf(_clamped_pos.y, margin, vp_size.y - margin)
	_visible_now = true
	_overlay.visible = true
	_overlay.queue_redraw()

func _make_overlay() -> Control:
	var c: Control = Control.new()
	c.name = "ObjectiveOverlay"
	return c

func _draw_overlay() -> void:
	if not _has_target:
		return
	var accent: Color = Color(0.25, 0.55, 1.0)
	var dim: Color = Color(0.25, 0.55, 1.0, 0.55)
	var col: Color = accent if not _is_behind else dim
	_draw_diamond(_clamped_pos, 10.0, col)
	if _arrow_dir.length_squared() > 0.01:
		_draw_arrow(_clamped_pos, _arrow_dir, col)
	var text: String = _label
	if _dist_m > 0.0:
		text += "  " + str(int(round(_dist_m))) + " m"
	if _is_behind:
		text += "  (behind)"
	_draw_text(text, _clamped_pos, col)

func _draw_diamond(center: Vector2, r: float, col: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -r),
		center + Vector2(r, 0.0),
		center + Vector2(0.0, r),
		center + Vector2(-r, 0.0),
	])
	_overlay.draw_polyline(pts, col, 2.0, true)
	var inner: PackedVector2Array = PackedVector2Array([
		center + Vector2(0.0, -r * 0.45),
		center + Vector2(r * 0.45, 0.0),
		center + Vector2(0.0, r * 0.45),
		center + Vector2(-r * 0.45, 0.0),
	])
	_overlay.draw_polyline(inner, col, 1.0, true)

func _draw_arrow(center: Vector2, dir: Vector2, col: Color) -> void:
	var tip: Vector2 = center + dir * 14.0
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	var a1: Vector2 = tip - dir * 10.0 + perp * 6.0
	var a2: Vector2 = tip - dir * 10.0 - perp * 6.0
	_overlay.draw_line(a1, tip, col, 2.0)
	_overlay.draw_line(a2, tip, col, 2.0)
	_overlay.draw_line(a1, a2, col, 1.5)

func _draw_text(text: String, anchor: Vector2, col: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	var fs: int = 14
	var tw: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var th: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).y
	var pos: Vector2 = anchor + Vector2(14.0, -th - 4.0)
	pos.x = clampf(pos.x, 4.0, _overlay.size.x - tw - 4.0)
	pos.y = clampf(pos.y, 4.0, _overlay.size.y - th - 4.0)
	_overlay.draw_rect(Rect2(pos - Vector2(4.0, 2.0), Vector2(tw + 8.0, th + 4.0)), Color(0.06, 0.07, 0.09, 0.85))
	_overlay.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
