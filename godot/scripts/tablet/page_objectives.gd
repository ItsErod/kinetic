extends Control
## KINETIC tablet page "objectives" (rerouted job s00_M5106, inbox M22). Follows the tablet page contract.
## Top: mode, time left (M:SS) and a phase chip, from the first group "match_state" or "match_timer" node, else the
## game mode node (dashes when nothing is there). Middle: RED and BLUE score bars sized by their share, from the first
## group "game_mode" or "mode_tdm" node (get_score(team), else its scores Dictionary). Bottom: objectives from groups
## "objectives" and "capture_zone" (meta map_label or the node name, owner team, progress 0 to 1) and, when a group
## "range_challenge" node exists, a RANGE CHALLENGE row: accept on it starts the challenge (the old Enter key, c55).
## Refreshes every REFRESH seconds while visible. Up and down move through the rows, back returns false.

const BG := Color(0.02, 0.04, 0.07)
const PANEL := Color(0.06, 0.08, 0.11, 0.9)
const TEXT := Color(0.92, 0.94, 0.96)
const MUTED := Color(0.55, 0.6, 0.66)
const RED := Color(1.0, 0.25, 0.2)
const BLUE := Color(0.25, 0.55, 1.0)
const CYAN := Color(0.3, 0.9, 1.0)
const AMBER := Color(1.0, 0.75, 0.2)
const REFRESH := 0.5
const DASH := "--"

var page_title := "OBJECTIVES"
var mode_label: Label
var time_label: Label
var phase_label: Label
var red_bar: ColorRect
var blue_bar: ColorRect
var score_label: Label
var bars: HBoxContainer
var list: VBoxContainer
var scroll: ScrollContainer
var items: Array[Dictionary] = []   # {node, kind}; kind "objective" or "challenge"
var selected := 0
var _timer: Timer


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
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	margin.add_child(outer)
	outer.add_child(_label(page_title, 40, TEXT))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 32)
	outer.add_child(top)
	mode_label = _label(DASH, 28, TEXT)
	top.add_child(mode_label)
	time_label = _label(DASH, 28, CYAN)
	top.add_child(time_label)
	phase_label = _label(DASH, 18, BG)
	var chip := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = CYAN
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(6)
	chip.add_theme_stylebox_override("panel", sb)
	chip.add_child(phase_label)
	top.add_child(chip)
	bars = HBoxContainer.new()
	bars.custom_minimum_size = Vector2(0, 18)
	bars.add_theme_constant_override("separation", 2)
	outer.add_child(bars)
	red_bar = ColorRect.new()
	red_bar.color = RED
	bars.add_child(red_bar)
	blue_bar = ColorRect.new()
	blue_bar.color = BLUE
	bars.add_child(blue_bar)
	score_label = _label("RED " + DASH + "   BLUE " + DASH, 22, MUTED)
	outer.add_child(score_label)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	_timer = Timer.new()
	_timer.wait_time = REFRESH
	_timer.timeout.connect(func() -> void:
		if is_visible_in_tree():
			refresh())
	add_child(_timer)
	if is_inside_tree():
		_timer.start()
	refresh()


func _label(t: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _first(groups: Array) -> Node:
	if not is_inside_tree():
		return null
	for g in groups:
		var n := get_tree().get_first_node_in_group(str(g))
		if n != null:
			return n
	return null


static func _read(n: Node, method: String, prop: String) -> Variant:
	if n == null:
		return null
	if n.has_method(method):
		return n.call(method)
	return n.get(prop)


static func clock_text(seconds: Variant) -> String:
	if seconds == null:
		return DASH
	var s := maxi(int(ceil(float(seconds))), 0)
	return "%d:%02d" % [s / 60, s % 60]


static func score_of(mode: Node, team: String) -> int:
	if mode == null:
		return -1
	if mode.has_method("get_score"):
		return int(mode.call("get_score", team))
	var sc: Variant = mode.get("scores")
	if sc is Dictionary:
		return int((sc as Dictionary).get(team, 0))
	return -1


func refresh() -> void:
	if mode_label == null:
		return
	var game := _first(["game_mode", "mode_tdm"])
	var state := _first(["match_state", "match_timer"])
	if state == null:
		state = game
	var mode: Variant = _read(state, "get_mode", "mode")
	if mode == null and game != null:
		mode = _read(game, "get_mode", "mode")
		if mode == null and game.is_in_group("mode_tdm"):
			mode = "TEAM DEATHMATCH"
	mode_label.text = DASH if mode == null else str(mode).to_upper()
	time_label.text = clock_text(_read(state, "get_time_left", "time_left"))
	var phase: Variant = _read(state, "get_phase", "phase")
	if phase == null and game != null and game.get("running") != null:
		phase = "ENDED" if bool(game.get("ended")) else ("LIVE" if bool(game.get("running")) else "WARMUP")
	phase_label.text = DASH if phase == null else str(phase).to_upper()
	var r := score_of(game, "red")
	var b := score_of(game, "blue")
	score_label.text = "RED %s   BLUE %s" % [DASH if r < 0 else str(r), DASH if b < 0 else str(b)]
	var total := maxi(r, 0) + maxi(b, 0)
	red_bar.size_flags_stretch_ratio = 1.0 if total == 0 else maxf(float(r) / float(total), 0.001)
	blue_bar.size_flags_stretch_ratio = 1.0 if total == 0 else maxf(float(b) / float(total), 0.001)
	for bar in [red_bar, blue_bar]:
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.modulate.a = 0.35 if total == 0 else 1.0
	_rebuild_list()


func _rebuild_list() -> void:
	items.clear()
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	if is_inside_tree():
		var ch := get_tree().get_first_node_in_group("range_challenge")
		if ch != null:
			items.append({"node": ch, "kind": "challenge"})
		var seen: Dictionary = {}
		for g in ["objectives", "capture_zone"]:
			for n in get_tree().get_nodes_in_group(g):
				if not seen.has(n):
					seen[n] = true
					items.append({"node": n, "kind": "objective"})
	if items.is_empty():
		list.add_child(_label("NO ACTIVE OBJECTIVES", 22, MUTED))
		return
	selected = clampi(selected, 0, items.size() - 1)
	for i in items.size():
		list.add_child(_item_row(items[i], i == selected))


func _item_row(it: Dictionary, sel: bool) -> PanelContainer:
	var n: Node = it["node"]
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL.lightened(0.08) if sel else PANEL
	sb.set_content_margin_all(10)
	if sel:
		sb.border_width_left = 4
		sb.border_color = CYAN
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	p.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	if str(it["kind"]) == "challenge":
		var t := _label("RANGE CHALLENGE", 22, TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		h.add_child(_label("ACCEPT TO START", 18, AMBER))
		return p
	var title := str(n.get_meta("map_label")) if n.has_meta("map_label") else str(n.name)
	var tl := _label(title.to_upper(), 22, TEXT)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tl)
	var owner_team: Variant = _read(n, "get_owner_team", "owner_team")
	var team := "" if owner_team == null else str(owner_team).to_lower()
	h.add_child(_label(team.to_upper() if team != "" else "NEUTRAL", 18,
			RED if team == "red" else (BLUE if team == "blue" else MUTED)))
	var prog: Variant = _read(n, "get_progress", "progress")
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.value = 0.0 if prog == null else clampf(float(prog), 0.0, 1.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	v.add_child(bar)
	return p


## Starts the range challenge (start_challenge(), else start()). Returns true when it did.
static func start_challenge(n: Node) -> bool:
	for m in ["start_challenge", "start"]:
		if n.has_method(m):
			n.call(m)
			return true
	return false


func handle_action(action: String) -> bool:
	match action:
		"up", "down":
			if items.is_empty():
				return false
			selected = clampi(selected + (1 if action == "down" else -1), 0, items.size() - 1)
			_rebuild_list()
			if is_inside_tree() and selected < list.get_child_count():
				scroll.ensure_control_visible(list.get_child(selected) as Control)
			return true
		"accept":
			if items.is_empty() or str(items[selected]["kind"]) != "challenge":
				return false
			return start_challenge(items[selected]["node"])
	return false


func on_shown(_args: Dictionary) -> void:
	refresh()


static func self_test() -> bool:
	var page: Control = (load("res://scripts/tablet/page_objectives.gd") as Script).new()
	page.call("_ready")
	var ok: bool = page.get("page_title") == "OBJECTIVES" and (page.get("time_label") as Label).text == DASH
	ok = ok and (page.get("mode_label") as Label).text == DASH and (page.get("phase_label") as Label).text == DASH
	ok = ok and (page.get("list") as Node).get_child_count() == 1 and page.call("handle_action", "back") == false
	ok = ok and clock_text(125.2) == "2:06" and clock_text(null) == DASH
	page.free()
	return ok
