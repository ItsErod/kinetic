extends Control
## KINETIC tablet page "leaderboards" (rerouted job s00_M5105, inbox M21). Follows the tablet page contract.
## Map tabs across the top (left and right switch), then a table of up to ROWS entries: RANK, PLAYER, TIME, TEAM tint.
## Data comes from the first group "leaderboard_client" node (online/leaderboard_client.gd): fetch_top(map_id, limit)
## returns a request id and answers with top_fetched(request_id, map_id, entries) or
## request_failed(request_id, kind, message). Entries are {rank, player_name, time_ms, team}.
## Up and down scroll, accept fetches again, back returns false, hover does nothing. No tokens or keys here.

const BG := Color(0.02, 0.04, 0.07)
const PANEL := Color(0.06, 0.08, 0.11, 0.9)
const TEXT := Color(0.92, 0.94, 0.96)
const MUTED := Color(0.55, 0.6, 0.66)
const RED := Color(1.0, 0.25, 0.2)
const BLUE := Color(0.25, 0.55, 1.0)
const CYAN := Color(0.3, 0.9, 1.0)
const AMBER := Color(1.0, 0.75, 0.2)
const MAPS := ["range", "parkour"]
const ROWS := 10
const HOST := "api.kinetic.erod.dev"
const ROW_STEP := 48

var page_title := "LEADERBOARDS"
var map_index := 0
var entries: Array = []
var loading := false
var offline := false
var request_id := -1
var tab_labels: Array[Label] = []
var table: VBoxContainer
var scroll: ScrollContainer
var info_label: Label
var status_label: Label
var _client: Node = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)
	var outer := VBoxContainer.new()
	outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_theme_constant_override("separation", 12)
	margin.add_child(outer)
	outer.add_child(_label(page_title, 40, TEXT))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 28)
	outer.add_child(tabs)
	for m in MAPS:
		var t := _label(str(m).to_upper(), 28, MUTED)
		tabs.add_child(t)
		tab_labels.append(t)
	var head := _row(["RANK", "PLAYER", "TIME"], MUTED, Color(0, 0, 0, 0))
	outer.add_child(head)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(scroll)
	table = VBoxContainer.new()
	table.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	table.add_theme_constant_override("separation", 4)
	scroll.add_child(table)
	info_label = _label("", 22, MUTED)
	outer.add_child(info_label)
	status_label = _label("", 18, MUTED)
	outer.add_child(status_label)
	refresh()


func _label(t: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## One table row: cells, then a team tint bar on the right.
func _row(cells: Array, col: Color, tint: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL if tint.a > 0.0 else Color(0, 0, 0, 0)
	sb.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var widths := [120, 0, 200]
	for i in cells.size():
		var l := _label(str(cells[i]), 22, col)
		if int(widths[i]) > 0:
			l.custom_minimum_size.x = widths[i]
		else:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
	var bar := ColorRect.new()
	bar.color = tint
	bar.custom_minimum_size = Vector2(8, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(bar)
	return p


static func team_tint(team: String) -> Color:
	match team.to_lower():
		"red":
			return RED
		"blue":
			return BLUE
	return MUTED


static func time_text(time_ms: int) -> String:
	return "%.2f" % (float(time_ms) / 1000.0)


func map_id() -> String:
	return str(MAPS[map_index])


func client() -> Node:
	if _client != null and is_instance_valid(_client):
		return _client
	_client = null
	if is_inside_tree():
		_client = get_tree().get_first_node_in_group("leaderboard_client")
	if _client != null:
		if _client.has_signal("top_fetched") and not _client.is_connected("top_fetched", _on_top):
			_client.connect("top_fetched", _on_top)
		if _client.has_signal("request_failed") and not _client.is_connected("request_failed", _on_failed):
			_client.connect("request_failed", _on_failed)
	return _client


## Asks the client again for the current map.
func refresh() -> void:
	var c := client()
	offline = false
	if c != null and c.has_method("fetch_top"):
		loading = true
		request_id = int(c.call("fetch_top", map_id(), ROWS))
	else:
		loading = false
		request_id = -1
		entries = []
	_redraw()


func _on_top(id: int, map: String, list: Array) -> void:
	if id != request_id or map != map_id():
		return
	loading = false
	entries = list.slice(0, ROWS)
	_redraw()


func _on_failed(id: int, _kind: String, _message: String) -> void:
	if id != request_id:
		return
	loading = false
	offline = true
	_redraw()


func _redraw() -> void:
	if table == null:
		return
	for i in tab_labels.size():
		tab_labels[i].add_theme_color_override("font_color", CYAN if i == map_index else MUTED)
	for c in table.get_children():
		table.remove_child(c)
		c.queue_free()
	for e in entries:
		var d: Dictionary = e if e is Dictionary else {}
		table.add_child(_row([str(d.get("rank", "")), str(d.get("player_name", "")),
				time_text(int(d.get("time_ms", 0)))], TEXT, team_tint(str(d.get("team", "")))))
	if offline:
		info_label.text = "OFFLINE, RESULTS SHOWN ARE LOCAL"
		info_label.add_theme_color_override("font_color", AMBER)
	else:
		info_label.add_theme_color_override("font_color", MUTED)
		info_label.text = "LOADING" if loading else ("NO TIMES YET" if entries.is_empty() else "")
	var c := _client if _client != null and is_instance_valid(_client) else null
	var mode := "NO CLIENT"
	if c != null:
		mode = "OFFLINE MOCK" if bool(c.get("mock_mode")) else "CONNECTED"
	status_label.text = HOST + "   " + mode


func handle_action(action: String) -> bool:
	match action:
		"left", "right":
			var n := MAPS.size()
			map_index = (map_index + (1 if action == "right" else -1) + n) % n
			scroll.scroll_vertical = 0
			entries = []
			refresh()
			return true
		"up", "down":
			scroll.scroll_vertical = maxi(0, scroll.scroll_vertical + (ROW_STEP if action == "down" else -ROW_STEP))
			return true
		"accept":
			refresh()
			return true
	return false


func on_shown(_args: Dictionary) -> void:
	refresh()


static func self_test() -> bool:
	var page: Control = (load("res://scripts/tablet/page_leaderboards.gd") as Script).new()
	page.call("_ready")
	var ok: bool = page.get("page_title") == "LEADERBOARDS" and (page.get("entries") as Array).is_empty()
	ok = ok and not bool(page.get("loading")) and (page.get("info_label") as Label).text == "NO TIMES YET"
	ok = ok and page.call("handle_action", "right") == true and page.call("map_id") == "parkour"
	ok = ok and page.call("handle_action", "back") == false and time_text(61234) == "61.23"
	page.free()
	return ok
