extends Control
## KINETIC tablet page "settings_controls" (rerouted job s00_M5104, inbox M20). Follows the tablet page contract.
## Section one changes control settings with left and right (accept toggles on and off): mouse sensitivity, invert Y,
## toggle crouch, toggle aim, gamepad deadzone. Every change saves and calls settings_store.apply_key when that file
## exists (else it saves straight to user://settings.cfg). Section two lists the key bindings, read only for now.
## signal setting_changed(key, value).

signal setting_changed(key: String, value: Variant)

const BG := Color(0.02, 0.04, 0.07)
const PANEL := Color(0.06, 0.08, 0.11, 0.9)
const TEXT := Color(0.92, 0.94, 0.96)
const MUTED := Color(0.55, 0.6, 0.66)
const CYAN := Color(0.3, 0.9, 1.0)
const STORE_PATH := "res://scripts/tablet/settings_store.gd"
const CFG_PATH := "user://settings.cfg"
const SECTION := "tablet_settings"

## [key, label, kind, min, max, step, default]
const SETTINGS := [
	["mouse_sens_mult", "MOUSE SENSITIVITY", "float", 0.25, 3.0, 0.05, 1.0],
	["invert_y", "INVERT Y", "bool", 0, 0, 0, false],
	["toggle_crouch", "TOGGLE CROUCH", "bool", 0, 0, 0, false],
	["toggle_ads", "TOGGLE AIM", "bool", 0, 0, 0, false],
	["gamepad_deadzone", "GAMEPAD DEADZONE", "float", 0.05, 0.5, 0.05, 0.15],
]
const BINDINGS := [
	["move_forward", "MOVE FORWARD"], ["move_back", "MOVE BACK"], ["move_left", "MOVE LEFT"],
	["move_right", "MOVE RIGHT"], ["jump", "JUMP"], ["crouch", "CROUCH"], ["walk", "WALK"], ["reload", "RELOAD"],
	["inspect", "INSPECT"], ["tablet", "TABLET"], ["fire", "FIRE"], ["aim", "AIM"],
]

var page_title := "CONTROLS"
var rows: Array[Dictionary] = []    # {key, kind, panel, value_label} ; kind "binding" for read only rows
var selected := 0
var scroll: ScrollContainer
var list: VBoxContainer
var _store: Script = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(STORE_PATH):
		_store = load(STORE_PATH) as Script
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	margin.add_child(outer)
	outer.add_child(_label(page_title, 40, TEXT))
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	_build_rows()
	refresh()


func _label(t: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _build_rows() -> void:
	list.add_child(_label("SETTINGS", 28, MUTED))
	for s in SETTINGS:
		_add_row(str(s[0]), str(s[1]), str(s[2]))
	list.add_child(_label("KEY BINDINGS", 28, MUTED))
	for b in BINDINGS:
		if InputMap.has_action(str(b[0])):
			_add_row(str(b[0]), str(b[1]), "binding")
	list.add_child(_label("REBIND: rebinding arrives in a later update.", 18, MUTED))


func _add_row(key: String, title: String, kind: String) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var name_l := _label(title, 22, TEXT)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(name_l)
	var val := _label("", 22, CYAN if kind != "binding" else MUTED)
	h.add_child(val)
	list.add_child(p)
	var index := rows.size()
	rows.append({"key": key, "kind": kind, "panel": p, "value_label": val})
	p.mouse_entered.connect(func() -> void: select(index))
	p.gui_input.connect(func(ev: InputEvent) -> void: _row_click(index, ev))


func _row_click(index: int, ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton):
		return
	var mb := ev as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	select(index)
	var w := (rows[index]["panel"] as Control).size.x
	if str(rows[index]["kind"]) == "float":
		handle_action("left" if mb.position.x < w * 0.5 else "right")
	else:
		handle_action("accept")


func _spec(key: String) -> Array:
	for s in SETTINGS:
		if str(s[0]) == key:
			return s
	return []


func value_of(key: String) -> Variant:
	var d: Variant = _spec(key)[6]
	if _store != null:
		return _store.call("get_value", key, d)
	var cf := ConfigFile.new()
	cf.load(CFG_PATH)
	return cf.get_value(SECTION, key, d)


func set_setting(key: String, value: Variant) -> void:
	if _store != null:
		_store.call("set_value", key, value)
		if is_inside_tree():
			_store.call("apply_key", get_tree(), key, value)
	else:
		var cf := ConfigFile.new()
		cf.load(CFG_PATH)
		cf.set_value(SECTION, key, value)
		cf.save(CFG_PATH)
	setting_changed.emit(key, value)
	refresh()


static func binding_text(action: String) -> String:
	if not InputMap.has_action(action):
		return "NOT BOUND"
	var evs := InputMap.action_get_events(action)
	if evs.is_empty():
		return "NOT BOUND"
	return evs[0].as_text().replace(" (Physical)", "").to_upper()


func refresh() -> void:
	for i in rows.size():
		var r := rows[i]
		var key := str(r["key"])
		var txt := ""
		match str(r["kind"]):
			"float":
				txt = "<  %.2f  >" % float(value_of(key))
			"bool":
				txt = "<  %s  >" % ("ON" if bool(value_of(key)) else "OFF")
			_:
				txt = binding_text(key)
		(r["value_label"] as Label).text = txt
		var sb := StyleBoxFlat.new()
		sb.bg_color = PANEL.lightened(0.08) if i == selected else PANEL
		sb.set_content_margin_all(10)
		if i == selected:
			sb.border_width_left = 4
			sb.border_color = CYAN
		(r["panel"] as PanelContainer).add_theme_stylebox_override("panel", sb)


func select(i: int) -> void:
	if rows.is_empty():
		return
	selected = clampi(i, 0, rows.size() - 1)
	refresh()
	if scroll != null and is_inside_tree():
		scroll.ensure_control_visible(rows[selected]["panel"] as Control)


func handle_action(action: String) -> bool:
	if rows.is_empty():
		return false
	var r := rows[selected]
	var key := str(r["key"])
	match action:
		"up":
			select(selected - 1)
			return true
		"down":
			select(selected + 1)
			return true
		"left", "right", "accept":
			match str(r["kind"]):
				"float":
					if action == "accept":
						return false
					var s := _spec(key)
					var v := float(value_of(key)) + (float(s[5]) if action == "right" else -float(s[5]))
					set_setting(key, snappedf(clampf(v, float(s[3]), float(s[4])), 0.01))
					return true
				"bool":
					set_setting(key, not bool(value_of(key)))
					return true
			return false
	return false


func on_shown(_args: Dictionary) -> void:
	refresh()


static func self_test() -> bool:
	var page: Control = (load("res://scripts/tablet/page_settings_controls.gd") as Script).new()
	page.call("_ready")
	var r: Array = page.get("rows")
	var ok: bool = r.size() >= 5 and page.get("page_title") == "CONTROLS"
	ok = ok and page.call("handle_action", "back") == false and page.call("handle_action", "down") == true
	ok = ok and int(page.get("selected")) == 1 and binding_text("kinetic_no_such_action") == "NOT BOUND"
	page.free()
	return ok
