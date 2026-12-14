extends CanvasLayer
## HUD: crosshair, ammo, health and armor, hit markers and a kill feed hook.

const PANEL_COLOR := Color(0.06, 0.07, 0.09, 0.85)
const TEXT_COLOR := Color(0.92, 0.9, 0.86)
const RED := Color(1.0, 0.25, 0.2)
const BLUE := Color(0.25, 0.55, 1.0)
const FONT_SIZE := 14


class Crosshair extends Control:
	var gap := 6.0
	var marker_time := 0.0
	var marker_color := Color(0.92, 0.9, 0.86)
	var draw_marker := true

	func _draw() -> void:
		var c := size * 0.5
		var col := Color(0.92, 0.9, 0.86)
		var l := 6.0
		draw_rect(Rect2(c + Vector2(-1, -gap - l), Vector2(2, l)), col)
		draw_rect(Rect2(c + Vector2(-1, gap), Vector2(2, l)), col)
		draw_rect(Rect2(c + Vector2(-gap - l, -1), Vector2(l, 2)), col)
		draw_rect(Rect2(c + Vector2(gap, -1), Vector2(l, 2)), col)
		if draw_marker and marker_time > 0.0:
			var m := 7.0
			var a := Color(marker_color, clampf(marker_time / 0.25, 0.0, 1.0))
			draw_line(c + Vector2(-m, -m), c + Vector2(-3, -3), a, 2.0)
			draw_line(c + Vector2(m, -m), c + Vector2(3, -3), a, 2.0)
			draw_line(c + Vector2(-m, m), c + Vector2(-3, 3), a, 2.0)
			draw_line(c + Vector2(m, m), c + Vector2(3, 3), a, 2.0)


var root: Control
var crosshair: Crosshair
var ammo_label: Label
var status_label: Label
var health_bar: ColorRect
var armor_bar: ColorRect
var health_label: Label
var armor_label: Label

var _last_ammo := -1
var _fire_kick := 0.0
var _last_hits := -1
var _last_kills := -1
var _flash_time := 0.0

const BAR_W := 160.0


func _ready() -> void:
	add_to_group("hud")
	layer = 5
	root = Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(root)

	crosshair = Crosshair.new()
	crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	root.add_child(crosshair)

	# Ammo panel, bottom right.
	var ammo_panel := _make_panel()
	ammo_panel.anchor_left = 1.0
	ammo_panel.anchor_right = 1.0
	ammo_panel.anchor_top = 1.0
	ammo_panel.anchor_bottom = 1.0
	ammo_panel.offset_left = -150
	ammo_panel.offset_right = -16
	ammo_panel.offset_top = -64
	ammo_panel.offset_bottom = -16
	root.add_child(ammo_panel)
	ammo_label = _make_label(FONT_SIZE + 6)
	ammo_label.position = Vector2(8, 2)
	ammo_panel.add_child(ammo_label)
	status_label = _make_label(FONT_SIZE - 2)
	status_label.position = Vector2(8, 28)
	ammo_panel.add_child(status_label)

	# Health and armor panel, bottom left.
	var vit_panel := _make_panel()
	vit_panel.anchor_top = 1.0
	vit_panel.anchor_bottom = 1.0
	vit_panel.offset_left = 16
	vit_panel.offset_right = 16 + BAR_W + 60
	vit_panel.offset_top = -64
	vit_panel.offset_bottom = -16
	root.add_child(vit_panel)
	health_label = _make_label(FONT_SIZE - 2)
	health_label.position = Vector2(8, 3)
	vit_panel.add_child(health_label)
	health_bar = _make_bar(vit_panel, Vector2(52, 8), RED)
	armor_label = _make_label(FONT_SIZE - 2)
	armor_label.position = Vector2(8, 25)
	vit_panel.add_child(armor_label)
	armor_bar = _make_bar(vit_panel, Vector2(52, 30), BLUE)


func _make_panel() -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_COLOR
	sb.border_color = Color(0.2, 0.22, 0.26, 0.9)
	sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _make_label(fs: int) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", TEXT_COLOR)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l


func _make_bar(parent: Control, pos: Vector2, col: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03, 0.9)
	bg.position = pos
	bg.size = Vector2(BAR_W, 10)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(bg)
	var fg := ColorRect.new()
	fg.color = col
	fg.position = pos
	fg.size = Vector2(BAR_W, 10)
	fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(fg)
	return fg


func _process(delta: float) -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	# Hide while a pause menu is visible.
	var paused_menu := false
	for pm in tree.get_nodes_in_group("pause_menu"):
		if is_instance_valid(pm) and "visible" in pm and pm.visible:
			paused_menu = true
			break
	visible = not paused_menu
	if paused_menu:
		return

	_flash_time += delta
	_update_ammo(tree, delta)
	_update_vitals(tree)
	_update_range(tree, delta)
	_update_crosshair(tree, delta)


func _first(tree: SceneTree, group: String) -> Node:
	var n = tree.get_first_node_in_group(group)
	if n != null and is_instance_valid(n):
		return n
	return null


func _update_ammo(tree: SceneTree, delta: float) -> void:
	var gun := _first(tree, "gun")
	_fire_kick = maxf(_fire_kick - delta * 4.0, 0.0)
	if gun == null:
		ammo_label.text = "-- / --"
		status_label.text = ""
		return
	var ammo := 0
	var reloading := false
	if "ammo" in gun:
		ammo = int(gun.ammo)
	if "reloading" in gun:
		reloading = bool(gun.reloading)
	if _last_ammo >= 0 and ammo < _last_ammo:
		_fire_kick = 1.0
	_last_ammo = ammo
	ammo_label.text = "%02d" % ammo
	if reloading:
		status_label.text = "RELOADING"
		status_label.add_theme_color_override("font_color", BLUE)
	elif ammo < 8:
		status_label.text = "LOW" if fmod(_flash_time, 0.5) < 0.25 else ""
		status_label.add_theme_color_override("font_color", RED)
	else:
		status_label.text = "CARBINE"
		status_label.add_theme_color_override("font_color", TEXT_COLOR)
	if ammo < 8 and not reloading:
		ammo_label.add_theme_color_override("font_color", RED)
	else:
		ammo_label.add_theme_color_override("font_color", TEXT_COLOR)


func _read_stat(obj: Node, key: String, fallback: float) -> float:
	if obj == null:
		return fallback
	if key in obj:
		var v = obj.get(key)
		if v is float or v is int:
			return float(v)
	if obj.has_meta(key):
		var m = obj.get_meta(key)
		if m is float or m is int:
			return float(m)
	return fallback


func _update_vitals(tree: SceneTree) -> void:
	var player := _first(tree, "player")
	var hp := _read_stat(player, "health", 100.0)
	var ar := _read_stat(player, "armor", 50.0)
	health_label.text = "HP %d" % int(hp)
	armor_label.text = "AR %d" % int(ar)
	health_bar.size.x = BAR_W * clampf(hp / 100.0, 0.0, 1.0)
	armor_bar.size.x = BAR_W * clampf(ar / 100.0, 0.0, 1.0)


func _update_range(tree: SceneTree, delta: float) -> void:
	crosshair.marker_time = maxf(crosshair.marker_time - delta, 0.0)
	crosshair.draw_marker = tree.get_first_node_in_group("hit_marker") == null
	var rng := _first(tree, "range")
	if rng == null:
		return
	var hits := 0
	var kills := 0
	if "hits" in rng:
		hits = int(rng.hits)
	if "kills" in rng:
		kills = int(rng.kills)
	if _last_hits < 0:
		_last_hits = hits
	if _last_kills < 0:
		_last_kills = kills
	if kills > _last_kills:
		crosshair.marker_time = 0.3
		crosshair.marker_color = RED
		var feed := _first(tree, "kill_feed")
		if feed != null and feed.has_method("add_kill"):
			feed.add_kill("YOU", "TARGET", "blue", "carbine")
	elif hits > _last_hits:
		crosshair.marker_time = 0.2
		crosshair.marker_color = TEXT_COLOR
	_last_hits = hits
	_last_kills = kills


func _update_crosshair(tree: SceneTree, _delta: float) -> void:
	var speed := 0.0
	var player := _first(tree, "player")
	if player != null and "velocity" in player:
		var v = player.velocity
		if v is Vector3:
			speed = Vector2(v.x, v.z).length()
	var target_gap := 5.0 + minf(speed, 20.0) * 0.6 + _fire_kick * 8.0
	if Input.is_action_pressed("fire"):
		target_gap += 3.0
	crosshair.gap = lerpf(crosshair.gap, target_gap, 0.35)
	crosshair.queue_redraw()
