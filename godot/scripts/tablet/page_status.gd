extends Control
## KINETIC tablet status page (rerouted job c50, inbox M10): the old wrist tablet status readouts (speed, ammo, range
## targets down) as a page for the device viewport, shown until the tablet_ui shell (c51) takes over. Follows the
## TABLET PAGE CONTRACT in docs/kb/briefs/tablet.md: page_title, refresh(), handle_action(). Reads the player, gun
## and range nodes through their groups, duck typed. The old LOOK line is gone with the PSX look.

const BG := Color(0.02, 0.04, 0.07)
const PANEL := Color(0.06, 0.08, 0.11, 0.9)
const TEXT := Color(0.92, 0.94, 0.96)
const MUTED := Color(0.55, 0.6, 0.66)
const RED := Color(1.0, 0.25, 0.2)
const BLUE := Color(0.25, 0.55, 1.0)
const CYAN := Color(0.3, 0.9, 1.0)

var page_title := "STATUS"
var speed_label: Label
var ammo_label: Label
var kills_label: Label
var _t := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 64)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	margin.add_child(col)
	var title := _label(col, page_title, 40, TEXT)
	title.name = "Title"
	var accent := HBoxContainer.new()
	accent.add_theme_constant_override("separation", 0)
	col.add_child(accent)
	for c in [RED, BLUE]:
		var r := ColorRect.new()
		r.color = c
		r.custom_minimum_size = Vector2(120, 4)
		accent.add_child(r)
	speed_label = _row(col, "SPEED")
	ammo_label = _row(col, "AMMO")
	kills_label = _row(col, "TARGETS DOWN")
	_label(col, "TAB closes the tablet", 18, MUTED)
	refresh()


func _label(parent: Control, text: String, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _row(parent: Control, caption: String) -> Label:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.border_width_left = 4
	sb.border_color = CYAN
	sb.content_margin_left = 24
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	parent.add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	var cap := _label(row, caption, 22, MUTED)
	cap.custom_minimum_size = Vector2(300, 0)
	var v := _label(row, "-", 28, TEXT)
	v.name = caption.replace(" ", "_")
	return v


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.1:
		_t = 0.0
		refresh()


func refresh() -> void:
	if speed_label == null or not is_inside_tree():
		return
	var tree := get_tree()
	var player := tree.get_first_node_in_group("player")
	if player is CharacterBody3D:
		var v: Vector3 = (player as CharacterBody3D).velocity
		speed_label.text = "%.1f m/s" % Vector2(v.x, v.z).length()
	else:
		speed_label.text = "-"
	var gun := tree.get_first_node_in_group("gun")
	var ammo: Variant = gun.get("ammo") if gun != null and "ammo" in gun else null
	ammo_label.text = str(ammo) if ammo != null else "-"
	var range_node := tree.get_first_node_in_group("range")
	var kills: Variant = range_node.get("kills") if range_node != null and "kills" in range_node else null
	kills_label.text = str(kills) if kills != null else "-"


## Nothing to select on this page: every action falls through to the host (back closes or pops).
func handle_action(_action: String) -> bool:
	return false
