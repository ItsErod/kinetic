extends Control
## KINETIC wrist tablet page: stats_tracker totals (lifetime or this match) and best range times.
## Wiring: page_registry.gd registers it with the tablet UI (tablet_ui.gd register_page); no PARTS line.
## TABLET PAGE CONTRACT (docs/kb/briefs/tablet.md): fills its parent (1280 x 800 tablet viewport) with anchors and
## containers, fills_viewport is true, page_title, refresh(), handle_action ("left", "right" and "accept" switch
## lifetime and this match, "up" and "down" scroll the times, "back" returns false so the host goes back), on_shown,
## on_hidden. Mouse: hovering a row selects it, clicking a mode tab switches the mode. Joins group "tablet_pages".
## Data sources, all optional:
##   group "stats_tracker": get_stat(key, lifetime), accuracy(lifetime), signal stats_changed
##   group "profile_store": section "range_times" = {course_id: best time in ms}
##   group "run_timer": get_best_times() -> {course_id: best time in ms}
##   group "game_events": signal run_finished(runner, course_id, time_ms) updates the list live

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
const TIMES_SECTION := "range_times"
const VISIBLE_TIMES := 8
const STAT_ROWS := 10

var page_title := "STATS"
var fills_viewport := true
var active := false
## True shows lifetime totals, false shows the current match.
var show_lifetime := true
## First row of the best times list (scrolled with up and down).
var times_scroll := 0
## Times row under the mouse (-1 none).
var hovered_time := -1

var _stat_names: Array[Label] = []
var _stat_labels: Array[Label] = []
var _times_header: Label
var _time_rows: Array[PanelContainer] = []
var _time_labels: Array[Label] = []
var _time_values: Array[Label] = []
var _tabs: Array[PanelContainer] = []
var _tab_labels: Array[Label] = []
var _session_times: Dictionary = {}
var _connected: Array[Object] = []


func _init() -> void:
	add_to_group("tablet_pages")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	connect_sources()
	get_tree().node_added.connect(_on_node_added)
	refresh()


func on_shown(_args: Dictionary = {}) -> void:
	connect_sources()
	refresh()


func on_hidden() -> void:
	active = false

## Connects to stats_tracker and game_events nodes that exist now. Safe to call again.
func connect_sources() -> void:
	if not is_inside_tree():
		return
	var tracker := get_tree().get_first_node_in_group("stats_tracker")
	if tracker != null and tracker.has_signal("stats_changed") and not _connected.has(tracker):
		tracker.connect("stats_changed", _on_stats_changed)
		_connected.append(tracker)
	for n in get_tree().get_nodes_in_group("game_events"):
		if n.has_signal("run_finished") and not _connected.has(n):
			n.connect("run_finished", _on_run_finished)
			_connected.append(n)


## Lines shown in the stats block, as [label, value text] pairs.
func stat_rows() -> Array:
	var t := _tracker()
	var kills := _stat(t, "kills")
	var deaths := _stat(t, "deaths")
	var kd := kills / maxf(deaths, 1.0)
	var acc := 0.0
	if t != null and t.has_method("accuracy"):
		acc = float(t.call("accuracy", show_lifetime))
	var rows: Array = [
		["KILLS", "%d" % int(kills)],
		["DEATHS", "%d" % int(deaths)],
		["K/D", "%.2f" % kd],
		["ACCURACY", "%d%%" % roundi(acc * 100.0)],
		["HEADSHOTS", "%d" % int(_stat(t, "headshots"))],
		["WALL RUN", "%.0f m" % _stat(t, "wallrun_distance")],
		["SLIDES", "%d" % int(_stat(t, "slides"))],
		["MANTLES", "%d" % int(_stat(t, "mantles"))],
	]
	if show_lifetime:
		rows.append(["MATCHES", "%d" % int(_stat(t, "matches_played"))])
	return rows


## Best time per course in ms, merged from profile_store, run_timer and runs seen this session (lowest wins).
func best_times() -> Dictionary:
	var out: Dictionary = {}
	var store := _group_node("profile_store")
	if store != null and store.has_method("get_section"):
		_merge_times(out, store.call("get_section", TIMES_SECTION))
	var timer := _group_node("run_timer")
	if timer != null and timer.has_method("get_best_times"):
		_merge_times(out, timer.call("get_best_times"))
	_merge_times(out, _session_times)
	return out


## Courses sorted by name with their best time, as [course_id, time_ms] pairs.
func sorted_times() -> Array:
	var times := best_times()
	var keys := times.keys()
	keys.sort()
	var out: Array = []
	for k in keys:
		out.append([str(k), int(times[k])])
	return out


func handle_action(action: String) -> bool:
	match action:
		"left", "right", "accept":
			show_lifetime = not show_lifetime
		"up":
			times_scroll = maxi(times_scroll - 1, 0)
		"down":
			times_scroll = clampi(times_scroll + 1, 0, maxi(sorted_times().size() - VISIBLE_TIMES, 0))
		_:
			return false
	refresh()
	return true


func set_lifetime(on: bool) -> void:
	show_lifetime = on
	refresh()


func refresh() -> void:
	if _stat_labels.is_empty():
		return
	var rows := stat_rows()
	for i in _stat_labels.size():
		var has := i < rows.size()
		_stat_names[i].text = str(rows[i][0]) if has else ""
		_stat_labels[i].text = str(rows[i][1]) if has else ""
	for k in _tabs.size():
		var on := (k == 0) == show_lifetime
		_tabs[k].add_theme_stylebox_override("panel", _panel_style(on))
		_tab_labels[k].add_theme_color_override("font_color", CYAN if on else MUTED)
	_times_header.text = "BEST RANGE TIMES"
	var times := sorted_times()
	times_scroll = clampi(times_scroll, 0, maxi(times.size() - VISIBLE_TIMES, 0))
	for i in _time_labels.size():
		var idx := times_scroll + i
		var sel := i == hovered_time
		if idx < times.size():
			_time_labels[i].text = str(times[idx][0]).to_upper()
			_time_values[i].text = format_time(int(times[idx][1]))
		elif i == 0:
			_time_labels[i].text = "NO RUNS YET"
			_time_values[i].text = ""
		else:
			_time_labels[i].text = ""
			_time_values[i].text = ""
		_time_rows[i].visible = idx < times.size() or i == 0
		_time_rows[i].add_theme_stylebox_override("panel", _panel_style(sel))
		(_time_rows[i].get_child(0).get_child(0) as ColorRect).color = CYAN if sel else Color(0, 0, 0, 0)


## 83456 ms becomes "1:23.456".
static func format_time(ms: int) -> String:
	if ms < 0:
		return "--:--.---"
	var minutes := ms / 60000
	var seconds := (ms / 1000) % 60
	return "%d:%02d.%03d" % [minutes, seconds, ms % 1000]


func _merge_times(into: Dictionary, src: Variant) -> void:
	if not (src is Dictionary):
		return
	for k in src:
		var v: Variant = src[k]
		if not (v is int or v is float) or float(v) <= 0.0:
			continue
		var ms := int(v)
		var key := str(k)
		if not into.has(key) or ms < int(into[key]):
			into[key] = ms


func _stat(t: Node, key: String) -> float:
	if t == null or not t.has_method("get_stat"):
		return 0.0
	return float(t.call("get_stat", key, show_lifetime))


func _tracker() -> Node:
	return _group_node("stats_tracker")


func _group_node(group: String) -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(group)


func _on_stats_changed(_key: String = "", _m: float = 0.0, _l: float = 0.0) -> void:
	if is_visible_in_tree():
		refresh()


## Accepts run_finished(time_ms) from 02-architecture.md and longer forms like (runner, course_id, time_ms):
## the last number is the time and the first String is the course id ("range" when there is none).
func _on_run_finished(a: Variant = null, b: Variant = null, c: Variant = null) -> void:
	var course := "range"
	var ms := 0
	for v in [a, b, c]:
		if v is String and course == "range" and (v as String) != "":
			course = v
		elif v is int or v is float:
			ms = int(v)
	_merge_times(_session_times, {course: ms})
	refresh()


func _on_node_added(n: Node) -> void:
	if n.is_in_group("stats_tracker") or n.is_in_group("game_events"):
		connect_sources.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not active or not is_visible_in_tree():
		return
	for pair in [["ui_up", "up"], ["ui_down", "down"], ["ui_left", "left"], ["ui_right", "right"]]:
		if InputMap.has_action(pair[0]) and event.is_action_pressed(pair[0]):
			handle_action(pair[1])
			get_viewport().set_input_as_handled()
			return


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
	top.add_theme_constant_override("separation", 12)
	outer.add_child(top)
	var title := _label(page_title, FONT_TITLE, TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	for k in 2:
		var tab := PanelContainer.new()
		tab.mouse_filter = Control.MOUSE_FILTER_STOP
		var tl := _label("LIFETIME" if k == 0 else "THIS MATCH", FONT_BODY, MUTED)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tl.custom_minimum_size = Vector2(180, 48)
		tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tab.add_child(tl)
		var life := k == 0
		tab.gui_input.connect(func(e: InputEvent) -> void: _click(e, func() -> void: set_lifetime(life)))
		top.add_child(tab)
		_tabs.append(tab)
		_tab_labels.append(tl)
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
	left.add_theme_constant_override("separation", 6)
	cols.add_child(left)
	left.add_child(_label("COMBAT AND MOVEMENT", FONT_HEADING, MUTED))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(grid)
	for i in STAT_ROWS:
		var n := _label("", FONT_BODY, MUTED)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(n)
		var v := _label("", FONT_BODY, TEXT)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(v)
		_stat_names.append(n)
		_stat_labels.append(v)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	cols.add_child(right)
	_times_header = _label("", FONT_HEADING, MUTED)
	right.add_child(_times_header)
	for i in VISIBLE_TIMES:
		var row := PanelContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.custom_minimum_size = Vector2(0, 46)
		right.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 14)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(h)
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(6, 0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(bar)
		var n := _label("", FONT_BODY, TEXT)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(n)
		var v := _label("", FONT_BODY, CYAN)
		h.add_child(v)
		var idx := i
		row.mouse_entered.connect(func() -> void:
			hovered_time = idx
			refresh())
		row.mouse_exited.connect(func() -> void:
			if hovered_time == idx:
				hovered_time = -1
				refresh())
		_time_rows.append(row)
		_time_labels.append(n)
		_time_values.append(v)
	outer.add_child(_label("LEFT RIGHT lifetime or match    UP DOWN scroll    BACK return", FONT_SMALL, MUTED))


func _panel_style(selected: bool) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = PANEL_SELECTED if selected else PANEL
	st.set_corner_radius_all(4)
	st.content_margin_right = 16
	st.content_margin_left = 0
	return st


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
