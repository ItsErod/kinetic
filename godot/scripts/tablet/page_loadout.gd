extends Control
## KINETIC wrist tablet page: pick a primary, a sidearm, a blade and a tactical, saved through profile_store.
## Wiring: page_registry.gd registers it with the tablet UI (tablet_ui.gd register_page); no PARTS line.
## TABLET PAGE CONTRACT (docs/kb/briefs/tablet.md): fills its parent (1280 x 800 tablet viewport) with anchors and
## containers, fills_viewport is true, page_title, refresh(), handle_action("up" | "down" | "left" | "right" | "accept" |
## "back"), on_shown(args), on_hidden(). Mouse: hovering a slot row or an item selects it, a left click activates it
## (a slot row steps to the next item, an item is picked, the arrows step back and forward). "back" returns false so the
## host goes back a page. It joins group "tablet_pages" and builds all of its UI in code.
## Saved ids go to profile_store (group "profile_store") as loadout ids in the order [primary, sidearm, blade, tactical]
## (Ethan's four slots, docs/kb/05-decisions.md 2026-12-13 10:00 PM ET). Older three id loadouts load safely: each id
## goes to the slot whose catalog holds it (old secondary ids are sidearms) and the blade takes its default.
## When no profile_store exists the page still works and keeps the choice in memory.
## While active is true the page also reads the built-in ui_up, ui_down, ui_left, ui_right and ui_accept actions (for
## hosts that do not call handle_action themselves).

signal loadout_changed(slot: String, item_id: String)
signal loadout_saved(ids: Array[String])

## Tablet palette and font sizes (TABLET PAGE CONTRACT).
const BG := Color(0.02, 0.04, 0.07)
const PANEL := Color(0.06, 0.08, 0.11, 0.9)
const PANEL_SELECTED := Color(0.1, 0.14, 0.19, 0.95)
const TEXT := Color(0.92, 0.94, 0.96)
const MUTED := Color(0.55, 0.6, 0.66)
const RED := Color(1.0, 0.25, 0.2)
const BLUE := Color(0.25, 0.55, 1.0)
const CYAN := Color(0.3, 0.9, 1.0)
const AMBER := Color(1.0, 0.75, 0.2)
const FONT_TITLE := 40
const FONT_HEADING := 28
const FONT_BODY := 22
const FONT_SMALL := 18
const SLOT_LABELS := {"primary": "PRIMARY", "sidearm": "SIDEARM", "blade": "BLADE", "tactical": "TACTICAL"}
const SLOTS: Array[String] = ["primary", "sidearm", "blade", "tactical"]
const CATALOG := {
	"primary": [
		{"id": "carbine", "name": "VK-7 CARBINE"},
		{"id": "smg", "name": "HORNET SMG"},
		{"id": "dmr", "name": "LANCE DMR"},
		{"id": "shotgun", "name": "BREACH-12"},
	],
	"sidearm": [
		{"id": "sidearm", "name": "P9 SIDEARM"},
		{"id": "machine_pistol", "name": "STING MP"},
		{"id": "revolver", "name": "MAGNUM .44"},
	],
	"blade": [
		{"id": "combat_knife", "name": "COMBAT KNIFE"},
		{"id": "katana", "name": "KATANA"},
		{"id": "tactical_axe", "name": "TACTICAL AXE"},
	],
	"tactical": [
		{"id": "frag", "name": "FRAG"},
		{"id": "smoke", "name": "SMOKE"},
		{"id": "flash", "name": "FLASHBANG"},
		{"id": "pulse", "name": "PULSE SCANNER"},
	],
}

var page_title := "LOADOUT"
## The page lays itself out for the full tablet viewport (no legacy 512 x 320 scaling).
var fills_viewport := true
## True while this page is the one on screen. Keyboard reading only happens while active.
var active := false
## Save to disk through profile_store on every change. Off means save only on accept or save_loadout().
@export var autosave := true

var selection: Dictionary = {}
var focused_slot := 0
## Item row under the mouse in the item list (-1 when none).
var hovered_item := -1
var _rows: Array[PanelContainer] = []
var _row_names: Array[Label] = []
var _row_items: Array[Label] = []
var _row_bars: Array[ColorRect] = []
var _item_header: Label
var _item_box: VBoxContainer
var _item_rows: Array[PanelContainer] = []
var _saved_label: Label
var _hint: Label


func _init() -> void:
	add_to_group("tablet_pages")
	for slot in SLOTS:
		selection[slot] = str(CATALOG[slot][0]["id"])


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	load_from_profile()


func on_shown(_args: Dictionary = {}) -> void:
	active = false
	load_from_profile()


func on_hidden() -> void:
	active = false


## Reads the saved loadout ids. Unknown or missing ids fall back to each slot's first item.
func load_from_profile() -> void:
	var store := _store()
	if store != null and store.has_method("get_loadout_ids"):
		apply_ids(store.call("get_loadout_ids"))
	refresh()


## Applies ids in [primary, sidearm, blade, tactical] order. An id that fits another slot is placed there instead.
func apply_ids(ids: Array) -> void:
	var placed: Dictionary = {}
	for raw in ids:
		var id := str(raw)
		var slot := slot_of(id)
		if slot != "" and not placed.has(slot):
			selection[slot] = id
			placed[slot] = true
	for slot in SLOTS:
		if not placed.has(slot):
			selection[slot] = str(CATALOG[slot][0]["id"])


func get_ids() -> Array[String]:
	var out: Array[String] = []
	for slot in SLOTS:
		out.append(str(selection[slot]))
	return out


func get_item(slot: String) -> String:
	return str(selection.get(slot, ""))


## Sets a slot to an id from its catalog. Returns false for an unknown slot or id.
func set_item(slot: String, item_id: String) -> bool:
	if not CATALOG.has(slot) or _index_of(slot, item_id) < 0:
		return false
	if selection[slot] == item_id:
		return true
	selection[slot] = item_id
	loadout_changed.emit(slot, item_id)
	if autosave:
		save_loadout()
	refresh()
	return true


## Moves the focused slot's choice by dir (wraps around).
func cycle(dir: int) -> void:
	var slot := SLOTS[focused_slot]
	var items: Array = CATALOG[slot]
	var i := _index_of(slot, str(selection[slot]))
	i = posmod(i + dir, items.size())
	set_item(slot, str(items[i]["id"]))


func focus_slot(index: int) -> void:
	focused_slot = posmod(index, SLOTS.size())
	hovered_item = -1
	refresh()


## Picks the item at index in the focused slot's catalog.
func pick_item(index: int) -> bool:
	var items: Array = CATALOG[SLOTS[focused_slot]]
	if index < 0 or index >= items.size():
		return false
	return set_item(SLOTS[focused_slot], str(items[index]["id"]))


## Writes the loadout through profile_store and saves the file. Returns false when no store is present.
func save_loadout() -> bool:
	var ids := get_ids()
	var store := _store()
	var ok := false
	if store != null and store.has_method("set_loadout_ids"):
		store.call("set_loadout_ids", ids)
		if store.has_method("save_profile"):
			ok = bool(store.call("save_profile"))
		else:
			ok = true
	loadout_saved.emit(ids)
	return ok


func handle_action(action: String) -> bool:
	match action:
		"up":
			focus_slot(focused_slot - 1)
		"down":
			focus_slot(focused_slot + 1)
		"left":
			cycle(-1)
		"right":
			cycle(1)
		"accept":
			save_loadout()
			if _saved_label != null:
				_saved_label.text = "SAVED"
		_:
			# "back" and anything else: nothing to close here, the host goes back a page.
			return false
	return true


func refresh() -> void:
	if _rows.is_empty():
		return
	for i in SLOTS.size():
		var slot := SLOTS[i]
		var on := i == focused_slot
		_row_names[i].text = str(SLOT_LABELS[slot])
		_row_items[i].text = display_name(str(selection[slot]))
		_row_items[i].add_theme_color_override("font_color", TEXT if on else MUTED)
		_row_bars[i].color = CYAN if on else Color(0, 0, 0, 0)
		_rows[i].add_theme_stylebox_override("panel", _panel_style(on))
	var slot_now := SLOTS[focused_slot]
	_item_header.text = str(SLOT_LABELS[slot_now]) + " OPTIONS"
	var items: Array = CATALOG[slot_now]
	for c in _item_rows:
		c.queue_free()
	_item_rows.clear()
	for k in items.size():
		var picked := str(items[k]["id"]) == str(selection[slot_now])
		var sel := k == hovered_item or (hovered_item < 0 and picked)
		var row := _row(_item_box, str(items[k]["name"]), "EQUIPPED" if picked else "", sel, picked)
		var idx := k
		row.mouse_entered.connect(func() -> void: _hover_item(idx))
		row.gui_input.connect(func(e: InputEvent) -> void: _click(e, func() -> void: pick_item(idx)))
		_item_rows.append(row)


## The item rows on screen for the focused slot (for hosts and tests).
func item_row_count() -> int:
	return _item_rows.size()


static func slot_of(item_id: String) -> String:
	for slot in SLOTS:
		for item in CATALOG[slot]:
			if item["id"] == item_id:
				return slot
	return ""


static func display_name(item_id: String) -> String:
	for slot in SLOTS:
		for item in CATALOG[slot]:
			if item["id"] == item_id:
				return str(item["name"])
	return item_id.to_upper()


func _unhandled_input(event: InputEvent) -> void:
	if not active or not is_visible_in_tree():
		return
	for pair in [["ui_up", "up"], ["ui_down", "down"], ["ui_left", "left"], ["ui_right", "right"], ["ui_accept", "accept"]]:
		if InputMap.has_action(pair[0]) and event.is_action_pressed(pair[0]):
			handle_action(pair[1])
			get_viewport().set_input_as_handled()
			return


func _index_of(slot: String, item_id: String) -> int:
	var items: Array = CATALOG.get(slot, [])
	for i in items.size():
		if items[i]["id"] == item_id:
			return i
	return -1


func _store() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("profile_store")


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40 if side != "top" else 28)
	add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 18)
	margin.add_child(outer)
	var top := HBoxContainer.new()
	outer.add_child(top)
	var title := _label(page_title, FONT_TITLE, TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_saved_label = _label("", FONT_SMALL, CYAN)
	top.add_child(_saved_label)
	var accent := HBoxContainer.new()
	accent.add_theme_constant_override("separation", 0)
	outer.add_child(accent)
	for c in [RED, BLUE]:
		var line := ColorRect.new()
		line.color = c
		line.custom_minimum_size = Vector2(0, 3)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		accent.add_child(line)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 28)
	outer.add_child(cols)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.2
	left.add_theme_constant_override("separation", 12)
	cols.add_child(left)
	left.add_child(_label("SLOTS", FONT_HEADING, MUTED))
	for i in SLOTS.size():
		_add_slot_row(left, i)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	cols.add_child(right)
	_item_header = _label("", FONT_HEADING, MUTED)
	right.add_child(_item_header)
	_item_box = VBoxContainer.new()
	_item_box.add_theme_constant_override("separation", 10)
	right.add_child(_item_box)
	_hint = _label("UP DOWN slot    LEFT RIGHT item    ACCEPT save    BACK return", FONT_SMALL, MUTED)
	outer.add_child(_hint)


func _add_slot_row(parent: Control, i: int) -> void:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.custom_minimum_size = Vector2(0, 84)
	parent.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)
	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(6, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(text)
	var slot_name := _label("", FONT_SMALL, MUTED)
	text.add_child(slot_name)
	var item := _label("", FONT_HEADING, TEXT)
	text.add_child(item)
	var prev := _arrow("<", func() -> void:
		focus_slot(i)
		cycle(-1))
	h.add_child(prev)
	var next := _arrow(">", func() -> void:
		focus_slot(i)
		cycle(1))
	h.add_child(next)
	row.mouse_entered.connect(func() -> void:
		if focused_slot != i:
			focus_slot(i))
	row.gui_input.connect(func(e: InputEvent) -> void: _click(e, func() -> void:
		focus_slot(i)
		cycle(1)))
	_rows.append(row)
	_row_names.append(slot_name)
	_row_items.append(item)
	_row_bars.append(bar)


func _arrow(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(56, 56)
	b.add_theme_font_size_override("font_size", FONT_HEADING)
	b.add_theme_color_override("font_color", CYAN)
	b.pressed.connect(on_press)
	return b


## A selectable row: a cyan bar on the left edge and a lighter panel when selected.
func _row(parent: Control, text: String, tag: String, selected: bool, strong: bool) -> PanelContainer:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.custom_minimum_size = Vector2(0, 60)
	row.add_theme_stylebox_override("panel", _panel_style(selected))
	parent.add_child(row)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(h)
	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(6, 0)
	bar.color = CYAN if selected else Color(0, 0, 0, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	var l := _label(text, FONT_BODY, TEXT if strong or selected else MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	if tag != "":
		var t := _label(tag, FONT_SMALL, CYAN)
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		h.add_child(t)
	return row


func _panel_style(selected: bool) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = PANEL_SELECTED if selected else PANEL
	st.set_corner_radius_all(4)
	st.content_margin_right = 16
	return st


func _hover_item(i: int) -> void:
	if hovered_item == i:
		return
	hovered_item = i
	refresh()


static func _click(e: InputEvent, action: Callable) -> void:
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			action.call()


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
