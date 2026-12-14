extends PanelContainer
## KINETIC tablet slot card (rerouted job s00_M5103, inbox M19). A reusable card for the loadout and customize pages:
## one loadout slot (PRIMARY, SIDEARM, BLADE or TACTICAL) with the item in it.
##   setup(slot, item, sub, tint), set_selected(on), set_locked(on), activate(), get_preview_rect() -> Rect2
##   signal activated(slot_name), signal hovered(slot_name)
## The preview area is a placeholder outline with a hatch; a 3D preview can sit on get_preview_rect() later.

signal activated(slot_name: String)
signal hovered(slot_name: String)

const PANEL := Color(0.06, 0.08, 0.11, 0.9)
const TEXT := Color(0.92, 0.94, 0.96)
const MUTED := Color(0.55, 0.6, 0.66)
const CYAN := Color(0.3, 0.9, 1.0)
const AMBER := Color(1.0, 0.75, 0.2)
const MIN_SIZE := Vector2(300, 220)

var slot_name := ""
var item_name := ""
var item_sub := ""
var tint := CYAN
var selected := false
var locked := false

var slot_label: Label
var name_label: Label
var sub_label: Label
var lock_label: Label
var preview: Control
var _box: StyleBoxFlat


func _init() -> void:
	custom_minimum_size = MIN_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	_box = StyleBoxFlat.new()
	_box.bg_color = PANEL
	_box.set_border_width_all(2)
	_box.set_corner_radius_all(6)
	_box.set_content_margin_all(12)
	add_theme_stylebox_override("panel", _box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	add_child(v)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(top)
	slot_label = _label(18, MUTED)
	slot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(slot_label)
	lock_label = _label(18, AMBER)
	lock_label.text = "LOCKED"
	top.add_child(lock_label)
	preview = Preview.new()
	preview.set("card", self)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.custom_minimum_size = Vector2(0, 90)
	v.add_child(preview)
	name_label = _label(28, TEXT)
	v.add_child(name_label)
	sub_label = _label(18, MUTED)
	v.add_child(sub_label)
	mouse_entered.connect(func() -> void: hovered.emit(slot_name))
	_refresh()


func _label(font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.clip_text = true
	return l


func setup(slot: String, item: String, sub: String, tint_color: Color = CYAN) -> void:
	slot_name = slot
	item_name = item
	item_sub = sub
	tint = tint_color
	_refresh()


func set_selected(on: bool) -> void:
	selected = on
	_refresh()


func set_locked(on: bool) -> void:
	locked = on
	_refresh()


func border_color() -> Color:
	return CYAN if selected else MUTED


func activate() -> void:
	activated.emit(slot_name)


## The preview area in this card's own coordinates.
func get_preview_rect() -> Rect2:
	return Rect2(preview.position + preview.get_parent_control().position, preview.size)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			activate()
			accept_event()


func _refresh() -> void:
	if slot_label == null:
		return
	slot_label.text = slot_name.to_upper()
	name_label.text = item_name
	sub_label.text = item_sub
	lock_label.visible = locked
	_box.border_color = border_color()
	_box.bg_color = PANEL.lightened(0.08) if selected else PANEL
	name_label.modulate = Color(1, 1, 1, 0.5) if locked else Color.WHITE
	preview.queue_redraw()


## Placeholder silhouette: a rounded outline in the tint with a diagonal hatch of 6 thin lines.
class Preview extends Control:
	var card: Object = null

	func _draw() -> void:
		if card == null or size.x <= 4.0 or size.y <= 4.0:
			return
		var col: Color = card.get("tint")
		if bool(card.get("locked")):
			col = col.darkened(0.5)
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		var sb := StyleBoxFlat.new()
		sb.draw_center = false
		sb.border_color = col
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(10)
		draw_style_box(sb, r)
		var faint := Color(col, 0.35)
		for i in 6:
			var t := (float(i) + 1.0) / 7.0
			var x := r.position.x + r.size.x * t
			var a := Vector2(x - r.size.y * 0.5, r.end.y - 4.0)
			var b := Vector2(x + r.size.y * 0.5, r.position.y + 4.0)
			a.x = clampf(a.x, r.position.x + 4.0, r.end.x - 4.0)
			b.x = clampf(b.x, r.position.x + 4.0, r.end.x - 4.0)
			draw_line(a, b, faint, 1.0)


static func self_test() -> bool:
	var script: Script = load("res://scripts/tablet/slot_card.gd")
	var c: PanelContainer = script.new()
	c.call("setup", "PRIMARY", "Carbine", "5.56, 30 rounds")
	var ok: bool = c.get("slot_name") == "PRIMARY" and (c.get("name_label") as Label).text == "Carbine"
	var before: Color = c.call("border_color")
	c.call("set_selected", true)
	ok = ok and before == MUTED and c.call("border_color") == CYAN
	c.call("set_locked", true)
	ok = ok and (c.get("lock_label") as Label).visible
	var got: Array[String] = []
	c.connect("activated", func(s: String) -> void: got.append(s))
	c.call("activate")
	ok = ok and got == ["PRIMARY"]
	ok = ok and c.custom_minimum_size == MIN_SIZE
	c.free()
	return ok
