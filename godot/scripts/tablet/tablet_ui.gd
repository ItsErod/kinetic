extends Control
## KINETIC TabletUI shell (rerouted job c51, inbox M11): the one tablet UI reused in the ready room, the hub and in
## matches. 1280 x 800, joins group "tablet_ui". Lives in a tablet_device viewport (UIRoot) or any Control.
##
## Page registry: register_page(id, script_path). Pages are made lazily with load(path).new() and cached. An id that
## is not registered, or whose file is missing, shows scripts/tablet/page_placeholder.gd when it exists, else a built in
## fallback panel, titled with the id.
## Menu stack: push_page(id, args), pop_page(), replace_page(id, args), reset_to(id, args), current_page_id(),
## stack_depth(), current_page(). Pages get on_shown(args) and on_hidden() when they have them. signal page_changed(id).
## Chrome: top bar with a breadcrumb (MAIN MENU > SETTINGS > AUDIO), clock, signal and battery glyphs, a red and blue
## accent line, and a bottom hint bar that follows the last input device (keyboard and mouse, or gamepad).
## Mode: mode = "main" or "ingame". In "ingame" a tab row (MAP, OBJECTIVES, SCOREBOARD, LOADOUT, SETTINGS, MESSAGES,
## LOGS, and MENU at the far right) sits under the top bar. tablet_prev and tablet_next (Q and E, shoulder buttons)
## switch tabs; a tab resets the stack to its root. MENU opens main_menu with {"in_match": true}.
## Navigation: ui_up, ui_down, ui_left, ui_right, ui_accept, ui_cancel (and Backspace) become the page contract actions
## through handle(action). When a page returns false for "back" the shell pops; at depth one in "main" mode back does
## nothing, in "ingame" mode it emits close_requested (the tablet lowers).
## Page signals navigate, back_requested and action_requested are connected when present; action_requested is
## re-emitted as this shell's action_requested(action_id, args).
## Legacy pages (LEGACY_PAGES) built for 512 x 320 sit in a Control scaled 2.5 unless they report fills_viewport true.
## Theme: tablet_theme.gd build_theme() when that file exists, else a small built in theme.
## Page change: a 0.12 s alpha dip on the content.
## ensure_input_actions() (static) adds tablet_prev, tablet_next and the gamepad buttons on "tablet" at run time when
## they are missing (input_setup.gd is shared, so it is not edited).

const TabletTuning = preload("res://scripts/tablet/tablet_tuning.gd")

signal page_changed(id: String)
signal action_requested(action_id: String, args: Dictionary)
signal close_requested

const BG := Color(0.02, 0.04, 0.07)
const PANEL := Color(0.06, 0.08, 0.11, 0.9)
const TEXT := Color(0.92, 0.94, 0.96)
const MUTED := Color(0.55, 0.6, 0.66)
const RED := Color(1.0, 0.25, 0.2)
const BLUE := Color(0.25, 0.55, 1.0)
const CYAN := Color(0.3, 0.9, 1.0)
const AMBER := Color(1.0, 0.75, 0.2)

const PLACEHOLDER_PATH := "res://scripts/tablet/page_placeholder.gd"
const THEME_PATH := "res://scripts/tablet/tablet_theme.gd"
const LEGACY_PAGES: Array[String] = ["loadout", "map", "stats"]
const LEGACY_SCALE := 2.5
const LEGACY_SIZE := Vector2(512, 320)
const TABS: Array = [["MAP", "map"], ["OBJECTIVES", "objectives"], ["SCOREBOARD", "scoreboard"],
	["LOADOUT", "loadout"], ["SETTINGS", "settings"], ["MESSAGES", "messages"], ["LOGS", "logs"]]
const MENU_TAB := "MENU"
const DIP_TIME := 0.12
const TOP_BAR_H := 64.0
const TAB_BAR_H := 54.0
const HINT_BAR_H := 44.0
const ACTION_MAP: Array = [["ui_up", "up"], ["ui_down", "down"], ["ui_left", "left"], ["ui_right", "right"],
	["ui_accept", "accept"], ["ui_cancel", "back"]]

var mode := "main":
	set(v):
		mode = v if v == "ingame" else "main"
		_layout()

var top_bar: Control
var breadcrumb: Label
var clock: Label
var tab_bar: HBoxContainer
var content: Control
var hint_bar: Label

var _paths: Dictionary = {}      ## id -> script path
var _cache: Dictionary = {}      ## id -> Control (the page)
var _holders: Dictionary = {}    ## id -> Control actually added to content (the page or its legacy wrapper)
var _stack: Array = []           ## [{"id": String, "args": Dictionary}]
var _tab_index := -1
var _dip := 0.0
var _gamepad := false
var _clock_t := 0.0


## A built in page for ids with no script: a title and a short line.
class FallbackPage:
	extends Control
	var page_title := ""
	var page_id := ""

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var box := VBoxContainer.new()
		box.set_anchors_preset(Control.PRESET_CENTER)
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(box)
		var t := Label.new()
		t.text = page_title
		t.add_theme_font_size_override("font_size", 40)
		t.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96))
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(t)
		var s := Label.new()
		s.text = "COMING SOON"
		s.add_theme_font_size_override("font_size", 22)
		s.add_theme_color_override("font_color", Color(0.55, 0.6, 0.66))
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(s)
		box.position = Vector2(640 - 200, 400 - 50)
		box.size = Vector2(400, 100)

	func refresh() -> void:
		pass

	func handle_action(_action: String) -> bool:
		return false


## Signal and battery glyphs, drawn.
class StatusGlyphs:
	extends Control

	func _init() -> void:
		custom_minimum_size = Vector2(76, 24)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := Color(0.92, 0.94, 0.96)
		for i in 4:
			var h := 6.0 + i * 4.0
			draw_rect(Rect2(Vector2(i * 7.0, 22.0 - h), Vector2(4, h)), c)
		draw_rect(Rect2(Vector2(38, 6), Vector2(30, 14)), c, false, 2.0)
		draw_rect(Rect2(Vector2(68, 10), Vector2(3, 6)), c)
		draw_rect(Rect2(Vector2(41, 9), Vector2(19, 8)), Color(0.3, 0.9, 1.0))


func _init() -> void:
	name = "TabletUI"
	add_to_group("tablet_ui")
	size = Vector2(TabletTuning.SCREEN_PX)
	custom_minimum_size = Vector2(TabletTuning.SCREEN_PX)


func _ready() -> void:
	ensure_input_actions()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_apply_theme()
	_build_chrome()
	_layout()
	_update_hints()


# --- Registry ---

func register_page(id: String, script_path: String) -> void:
	_paths[id] = script_path


func has_page(id: String) -> bool:
	return _paths.has(id) and ResourceLoader.exists(str(_paths[id]))


func registered_ids() -> Array:
	return _paths.keys()


## The page for id, made on first use and cached.
func page_for(id: String) -> Control:
	if _cache.has(id) and is_instance_valid(_cache[id]):
		return _cache[id]
	var page: Control = null
	if has_page(id):
		var s: Variant = load(str(_paths[id]))
		if s is Script and (s as Script).can_instantiate():
			var inst: Variant = (s as Script).new()
			if inst is Control:
				page = inst
			elif inst is Node:
				(inst as Node).free()
	if page == null:
		page = _placeholder(id)
	page.set_meta("tablet_page_id", id)
	_cache[id] = page
	_connect_page(page)
	return page


func _placeholder(id: String) -> Control:
	var title := id.replace("_", " ").to_upper()
	if ResourceLoader.exists(PLACEHOLDER_PATH):
		var s: Variant = load(PLACEHOLDER_PATH)
		if s is Script and (s as Script).can_instantiate():
			var inst: Variant = (s as Script).new()
			if inst is Control:
				var c := inst as Control
				if "page_title" in c:
					c.set("page_title", title)
				c.set_meta("tablet_placeholder", true)
				return c
			elif inst is Node:
				(inst as Node).free()
	var f := FallbackPage.new()
	f.page_title = title
	f.page_id = id
	f.set_meta("tablet_placeholder", true)
	return f


func is_placeholder(id: String) -> bool:
	var p := page_for(id)
	return p.has_meta("tablet_placeholder")


func _connect_page(page: Control) -> void:
	if page.has_signal("navigate"):
		page.connect("navigate", _on_page_navigate)
	if page.has_signal("back_requested"):
		page.connect("back_requested", _on_page_back)
	if page.has_signal("action_requested"):
		page.connect("action_requested", _on_page_action)


func _on_page_navigate(page_id: String, args: Dictionary = {}) -> void:
	push_page(page_id, args)


func _on_page_back() -> void:
	back()


func _on_page_action(action_id: String, args: Dictionary = {}) -> void:
	action_requested.emit(action_id, args)


# --- Stack ---

func push_page(id: String, args: Dictionary = {}) -> void:
	_stack.append({"id": id, "args": args})
	_show_top(true)


func pop_page() -> bool:
	if _stack.size() <= 1:
		return false
	_stack.pop_back()
	_show_top(false)
	return true


func replace_page(id: String, args: Dictionary = {}) -> void:
	if _stack.is_empty():
		push_page(id, args)
		return
	_stack[_stack.size() - 1] = {"id": id, "args": args}
	_show_top(true)


func reset_to(id: String, args: Dictionary = {}) -> void:
	_stack.clear()
	_stack.append({"id": id, "args": args})
	_show_top(true)


func current_page_id() -> String:
	return str(_stack.back()["id"]) if not _stack.is_empty() else ""


func stack_depth() -> int:
	return _stack.size()


func current_page() -> Control:
	return page_for(current_page_id()) if not _stack.is_empty() else null


func _show_top(with_args: bool) -> void:
	for id in _holders.keys():
		var h: Control = _holders[id]
		if is_instance_valid(h) and h.get_parent() == content:
			var old := page_for(str(id))
			if old.has_method("on_hidden"):
				old.call("on_hidden")
			content.remove_child(h)
	if _stack.is_empty():
		_update_breadcrumb()
		return
	var top: Dictionary = _stack.back()
	var id := str(top["id"])
	var page := page_for(id)
	var holder := _holder_for(id, page)
	content.add_child(holder)
	var args: Dictionary = top["args"] if with_args else top["args"]
	if page.has_method("on_shown"):
		page.call("on_shown", args)
	if page.has_method("refresh"):
		page.call("refresh")
	_tab_index = _tab_of(str(_stack[0]["id"])) if mode == "ingame" else -1
	_update_tabs()
	_update_breadcrumb()
	_dip = DIP_TIME
	content.modulate.a = 0.35
	page_changed.emit(id)


## The page itself, or for a legacy 512 x 320 page a Control scaled LEGACY_SCALE around it.
func _holder_for(id: String, page: Control) -> Control:
	if _holders.has(id) and is_instance_valid(_holders[id]):
		return _holders[id]
	var holder: Control = page
	var fills: bool = "fills_viewport" in page and bool(page.get("fills_viewport"))
	if LEGACY_PAGES.has(id) and not fills:
		var wrap := Control.new()
		wrap.name = "Legacy_" + id
		wrap.set_meta("tablet_legacy", true)
		wrap.size = LEGACY_SIZE
		wrap.scale = Vector2.ONE * LEGACY_SCALE
		page.size = LEGACY_SIZE
		wrap.add_child(page)
		holder = wrap
	else:
		page.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holders[id] = holder
	return holder


func is_legacy_wrapped(id: String) -> bool:
	return _holders.has(id) and is_instance_valid(_holders[id]) and (_holders[id] as Control).has_meta("tablet_legacy")


# --- Actions and tabs ---

## Sends a contract action to the current page. "back" that the page does not use pops, or closes in "ingame" mode.
func handle(action: String) -> bool:
	var page := current_page()
	var used := false
	if page != null and page.has_method("handle_action"):
		used = bool(page.call("handle_action", action))
	if used:
		return true
	if action == "back":
		back()
		return true
	return false


func back() -> void:
	if pop_page():
		return
	if mode == "ingame":
		close_requested.emit()


func tab_ids() -> Array[String]:
	var out: Array[String] = []
	for t in TABS:
		out.append(str(t[1]))
	return out


func current_tab() -> int:
	return _tab_index


func select_tab(i: int) -> void:
	if TABS.is_empty():
		return
	i = posmod(i, TABS.size())
	_tab_index = i
	reset_to(str(TABS[i][1]))


func next_tab() -> void:
	select_tab((_tab_index if _tab_index >= 0 else -1) + 1)


func prev_tab() -> void:
	select_tab((_tab_index if _tab_index >= 0 else 0) - 1)


## The MENU entry in "ingame" mode: the main menu with in_match, on top of the current tab.
func open_menu() -> void:
	push_page("main_menu", {"in_match": true})


func _tab_of(id: String) -> int:
	for i in TABS.size():
		if str(TABS[i][1]) == id:
			return i
	return -1


# --- Input ---

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var pad := event is InputEventJoypadButton or event is InputEventJoypadMotion
	var keys := event is InputEventKey or event is InputEventMouseButton
	if (pad and not _gamepad) or (keys and _gamepad):
		_gamepad = pad
		_update_hints()
	if mode == "ingame":
		if InputMap.has_action("tablet_prev") and event.is_action_pressed("tablet_prev"):
			prev_tab()
			get_viewport().set_input_as_handled()
			return
		if InputMap.has_action("tablet_next") and event.is_action_pressed("tablet_next"):
			next_tab()
			get_viewport().set_input_as_handled()
			return
	for pair in ACTION_MAP:
		if InputMap.has_action(pair[0]) and event.is_action_pressed(pair[0]):
			handle(str(pair[1]))
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_BACKSPACE:
		handle("back")
		get_viewport().set_input_as_handled()


func using_gamepad() -> bool:
	return _gamepad


## Adds the tablet input actions when they are missing: tablet_prev (Q, left shoulder), tablet_next (E, right
## shoulder), and gamepad Y and Back on "tablet" (Tab is set up by input_setup.gd).
static func ensure_input_actions() -> void:
	_ensure_action("tablet_prev", KEY_Q, JOY_BUTTON_LEFT_SHOULDER)
	_ensure_action("tablet_next", KEY_E, JOY_BUTTON_RIGHT_SHOULDER)
	if not InputMap.has_action("tablet"):
		_ensure_action("tablet", KEY_TAB, JOY_BUTTON_Y)
	_add_pad("tablet", JOY_BUTTON_Y)
	_add_pad("tablet", JOY_BUTTON_BACK)


static func _ensure_action(action: String, key: Key, pad: JoyButton) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var k := InputEventKey.new()
	k.physical_keycode = key
	InputMap.action_add_event(action, k)
	_add_pad(action, pad)


static func _add_pad(action: String, pad: JoyButton) -> void:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == pad:
			return
	var j := InputEventJoypadButton.new()
	j.button_index = pad
	InputMap.action_add_event(action, j)


# --- Chrome ---

func _apply_theme() -> void:
	if ResourceLoader.exists(THEME_PATH):
		var s: Variant = load(THEME_PATH)
		if s is Script:
			for m in (s as Script).get_script_method_list():
				if str(m["name"]) == "build_theme":
					var t: Variant = (s as Script).call("build_theme")
					if t is Theme:
						theme = t
						return
	var th := Theme.new()
	th.default_font_size = 22
	th.set_color("font_color", "Label", TEXT)
	th.set_color("font_color", "Button", TEXT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	th.set_stylebox("panel", "PanelContainer", sb)
	theme = th


func _build_chrome() -> void:
	var bg := ColorRect.new()
	bg.name = "Background"
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	content = Control.new()
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_PASS
	content.clip_contents = true
	add_child(content)
	top_bar = HBoxContainer.new()
	top_bar.name = "TopBar"
	top_bar.add_theme_constant_override("separation", 18)
	add_child(top_bar)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(16, 0)
	top_bar.add_child(pad)
	breadcrumb = _label(top_bar, "", 22, TEXT)
	breadcrumb.name = "Breadcrumb"
	breadcrumb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	breadcrumb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clock = _label(top_bar, "", 22, MUTED)
	clock.name = "Clock"
	clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var glyphs := StatusGlyphs.new()
	glyphs.name = "Glyphs"
	glyphs.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_bar.add_child(glyphs)
	var pad2 := Control.new()
	pad2.custom_minimum_size = Vector2(16, 0)
	top_bar.add_child(pad2)
	var accent := HBoxContainer.new()
	accent.name = "Accent"
	accent.add_theme_constant_override("separation", 0)
	add_child(accent)
	for c in [RED, BLUE]:
		var r := ColorRect.new()
		r.color = c
		r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.custom_minimum_size = Vector2(0, 3)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		accent.add_child(r)
	tab_bar = HBoxContainer.new()
	tab_bar.name = "Tabs"
	tab_bar.add_theme_constant_override("separation", 4)
	add_child(tab_bar)
	for i in TABS.size():
		tab_bar.add_child(_tab_button(str(TABS[i][0]), func() -> void: select_tab(i)))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_bar.add_child(spacer)
	tab_bar.add_child(_tab_button(MENU_TAB, open_menu))
	hint_bar = _label(self, "", 18, MUTED)
	hint_bar.name = "Hints"
	hint_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_bar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tick_clock()


func _tab_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(0, TAB_BAR_H - 10)
	b.pressed.connect(cb)
	return b


func _label(parent: Node, text: String, size_px: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _layout() -> void:
	if content == null:
		return
	var w := float(TabletTuning.SCREEN_PX.x)
	var h := float(TabletTuning.SCREEN_PX.y)
	top_bar.position = Vector2.ZERO
	top_bar.size = Vector2(w, TOP_BAR_H)
	var accent := get_node("Accent") as Control
	accent.position = Vector2(0, TOP_BAR_H)
	accent.size = Vector2(w, 3)
	var y := TOP_BAR_H + 3.0
	tab_bar.visible = mode == "ingame"
	if tab_bar.visible:
		tab_bar.position = Vector2(12, y + 4)
		tab_bar.size = Vector2(w - 24, TAB_BAR_H - 8)
		y += TAB_BAR_H
	content.position = Vector2(0, y)
	content.size = Vector2(w, h - y - HINT_BAR_H)
	hint_bar.position = Vector2(0, h - HINT_BAR_H)
	hint_bar.size = Vector2(w, HINT_BAR_H)
	_update_tabs()


func content_rect() -> Rect2:
	return Rect2(content.position, content.size) if content != null else Rect2()


func _update_tabs() -> void:
	if tab_bar == null:
		return
	for i in TABS.size():
		var b := tab_bar.get_child(i) as Button
		var on := i == _tab_index
		b.add_theme_color_override("font_color", CYAN if on else MUTED)
		b.add_theme_color_override("font_hover_color", CYAN if on else TEXT)


func _update_breadcrumb() -> void:
	if breadcrumb == null:
		return
	var parts: Array[String] = []
	for e in _stack:
		var p := page_for(str(e["id"]))
		var t := str(p.get("page_title")) if "page_title" in p else str(e["id"]).to_upper()
		parts.append(t.to_upper())
	breadcrumb.text = " > ".join(parts)


func breadcrumb_text() -> String:
	return breadcrumb.text if breadcrumb != null else ""


func _update_hints() -> void:
	if hint_bar == null:
		return
	if _gamepad:
		hint_bar.text = "D-PAD  MOVE      A  SELECT      B  BACK" + ("      LB / RB  TABS" if mode == "ingame" else "")
	else:
		hint_bar.text = "ARROWS  MOVE      ENTER  SELECT      ESC  BACK" + ("      Q / E  TABS" if mode == "ingame" else "")


func hint_text() -> String:
	return hint_bar.text if hint_bar != null else ""


func _tick_clock() -> void:
	if clock != null:
		var t := Time.get_time_dict_from_system()
		clock.text = "%02d:%02d" % [int(t["hour"]), int(t["minute"])]


func _process(delta: float) -> void:
	if _dip > 0.0:
		_dip = maxf(_dip - delta, 0.0)
		content.modulate.a = lerpf(1.0, 0.35, _dip / DIP_TIME)
	_clock_t += delta
	if _clock_t >= 1.0:
		_clock_t = 0.0
		_tick_clock()


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	# Detached cached pages belong to the shell, even if it never entered the tree.
	for id in _holders.keys():
		var h: Variant = _holders[id]
		if is_instance_valid(h) and (h as Control).get_parent() == null:
			(h as Control).free()
	for id in _cache.keys():
		var p: Variant = _cache[id]
		if is_instance_valid(p) and (p as Control).get_parent() == null:
			(p as Control).free()
