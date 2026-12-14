extends Control
## KINETIC wrist tablet page: stats_tracker totals (lifetime or this match) and best range times.
## Wiring: add as a child of the wrist tablet's SubViewport root (512 x 320), or let tablet_pages.gd host it.
## It joins group "tablet_pages". It builds all of its UI in code.
## Data sources, all optional:
##   group "stats_tracker": get_stat(key, lifetime), accuracy(lifetime), signal stats_changed
##   group "profile_store": section "range_times" = {course_id: best time in ms}
##   group "run_timer": get_best_times() -> {course_id: best time in ms}
##   group "game_events": signal run_finished(runner, course_id, time_ms) updates the list live
## Page contract: page_title, refresh(), handle_action("left" | "right" | "up" | "down") (see page_loadout.gd).

const PAGE_SIZE := Vector2(512, 320)
const CYAN := Color(0.3, 0.9, 1.0)
const DIM := Color(0.3, 0.9, 1.0, 0.45)
const TIMES_SECTION := "range_times"
const VISIBLE_TIMES := 3

var page_title := "STATS"
var active := false
## True shows lifetime totals, false shows the current match.
var show_lifetime := true
## First row of the best times list (scrolled with up and down).
var times_scroll := 0

var _stat_labels: Array[Label] = []
var _times_header: Label
var _time_labels: Array[Label] = []
var _session_times: Dictionary = {}
var _connected: Array[Object] = []


func _init() -> void:
	add_to_group("tablet_pages")
	size = PAGE_SIZE


func _ready() -> void:
	_build_ui()
	connect_sources()
	get_tree().node_added.connect(_on_node_added)
	refresh()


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


func refresh() -> void:
	if _stat_labels.is_empty():
		return
	var rows := stat_rows()
	for i in _stat_labels.size():
		if i < rows.size():
			_stat_labels[i].text = "%-10s %s" % [rows[i][0], rows[i][1]]
		else:
			_stat_labels[i].text = ""
	_times_header.text = "%s   BEST RANGE TIMES" % ("LIFETIME" if show_lifetime else "THIS MATCH")
	var times := sorted_times()
	times_scroll = clampi(times_scroll, 0, maxi(times.size() - VISIBLE_TIMES, 0))
	for i in _time_labels.size():
		var idx := times_scroll + i
		if idx < times.size():
			_time_labels[i].text = "%-14s %s" % [str(times[idx][0]).to_upper().substr(0, 14), format_time(int(times[idx][1]))]
		elif i == 0:
			_time_labels[i].text = "NO RUNS YET"
		else:
			_time_labels[i].text = ""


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
	bg.color = Color(0.02, 0.05, 0.09)
	bg.size = PAGE_SIZE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var title := _label("KINETIC // " + page_title, 26, CYAN)
	title.position = Vector2(20, 10)
	add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.position = Vector2(20, 50)
	grid.size = Vector2(472, 150)
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 2)
	add_child(grid)
	for i in 10:
		var l := _label("", 18, CYAN)
		l.custom_minimum_size = Vector2(224, 0)
		grid.add_child(l)
		_stat_labels.append(l)
	_times_header = _label("", 18, DIM)
	_times_header.position = Vector2(20, 214)
	add_child(_times_header)
	for i in VISIBLE_TIMES:
		var l := _label("", 18, CYAN)
		l.position = Vector2(20, 238 + i * 24)
		add_child(l)
		_time_labels.append(l)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
