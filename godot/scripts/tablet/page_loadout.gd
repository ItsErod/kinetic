extends Control
## KINETIC wrist tablet page: pick a primary, a sidearm, a blade and a tactical, saved through profile_store.
## Wiring: add as a child of the wrist tablet's SubViewport root (512 x 320), or let tablet_pages.gd host it.
## It joins group "tablet_pages". It builds all of its UI in code and needs no scene.
## Saved ids go to profile_store (group "profile_store") as loadout ids in the order [primary, sidearm, blade, tactical]
## (Ethan's four slots, docs/kb/05-decisions.md 2026-12-13 10:00 PM ET). Older three id loadouts load safely: each id
## goes to the slot whose catalog holds it (old secondary ids are sidearms) and the blade takes its default.
## When no profile_store exists the page still works and keeps the choice in memory.
##
## Page contract shared by every tablet page:
##   page_title: String            shown by a page host
##   refresh() -> void             re-reads data and redraws
##   handle_action(action) -> bool "up", "down", "left", "right", "accept", "back"; true when used
## While active is true the page also reads the built-in ui_up, ui_down, ui_left, ui_right and ui_accept actions.

signal loadout_changed(slot: String, item_id: String)
signal loadout_saved(ids: Array[String])

const PAGE_SIZE := Vector2(512, 320)
const CYAN := Color(0.3, 0.9, 1.0)
const DIM := Color(0.3, 0.9, 1.0, 0.45)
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
		{"id": "mono_blade", "name": "MONO BLADE"},
		{"id": "machete", "name": "CUTTER MACHETE"},
		{"id": "karambit", "name": "HOOK KARAMBIT"},
	],
	"tactical": [
		{"id": "frag", "name": "FRAG"},
		{"id": "smoke", "name": "SMOKE"},
		{"id": "flash", "name": "FLASHBANG"},
		{"id": "pulse", "name": "PULSE SCANNER"},
	],
}

var page_title := "LOADOUT"
## True while this page is the one on screen. Keyboard reading only happens while active.
var active := false
## Save to disk through profile_store on every change. Off means save only on accept or save_loadout().
@export var autosave := true

var selection: Dictionary = {}
var focused_slot := 0
var _rows: Array[Label] = []
var _hint: Label


func _init() -> void:
	add_to_group("tablet_pages")
	size = PAGE_SIZE
	for slot in SLOTS:
		selection[slot] = str(CATALOG[slot][0]["id"])


func _ready() -> void:
	_build_ui()
	load_from_profile()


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
	refresh()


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
		_:
			return false
	return true


func refresh() -> void:
	if _rows.is_empty():
		return
	for i in SLOTS.size():
		var slot := SLOTS[i]
		var name_text := display_name(str(selection[slot]))
		var mark := ">" if i == focused_slot else " "
		_rows[i].text = "%s %-9s <  %s  >" % [mark, slot.to_upper(), name_text]
		_rows[i].add_theme_color_override("font_color", CYAN if i == focused_slot else DIM)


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
	bg.color = Color(0.02, 0.05, 0.09)
	bg.size = PAGE_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var box := VBoxContainer.new()
	box.position = Vector2(20, 16)
	box.size = Vector2(472, 288)
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	box.add_child(_label("KINETIC // " + page_title, 28, CYAN))
	for i in SLOTS.size():
		_rows.append(_label("", 24, DIM))
		box.add_child(_rows[i])
	_hint = _label("UP/DOWN slot   LEFT/RIGHT item   ENTER save", 18, DIM)
	box.add_child(_hint)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
