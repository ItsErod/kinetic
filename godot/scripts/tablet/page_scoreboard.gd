## Child of the tablet host; page id "scoreboard".
extends Control

const BG := Color(0.02, 0.04, 0.07)
const PANEL := Color(0.06, 0.08, 0.11, 0.9)
const TEXT := Color(0.92, 0.94, 0.96)
const MUTED := Color(0.55, 0.6, 0.66)
const RED := Color(1.0, 0.25, 0.2)
const BLUE := Color(0.25, 0.55, 1.0)
const CYAN := Color(0.3, 0.9, 1.0)
const AMBER := Color(1.0, 0.75, 0.2)

var page_title: String = "SCOREBOARD"

var _sb: Node = null
var _rows: Array = []
var _sel: int = 0
var _timer: Timer = null
var _empty: Label = null
var _grid: GridContainer = null
var _profile_name: String = ""

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_grid = GridContainer.new()
	_grid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_grid.columns = 2
	add_child(_grid)
	_empty = Label.new()
	_empty.text = "WAITING FOR PLAYERS"
	_empty.add_theme_color_override("font_color", MUTED)
	_empty.add_theme_font_size_override("font_size", 28)
	_empty.set_anchors_preset(Control.PRESET_FULL_RECT)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_empty)
	_sb = get_tree().get_first_node_in_group("scoreboard")
	var ps := get_tree().get_first_node_in_group("profile_store")
	if ps != null and "player_name" in ps:
		_profile_name = str(ps.player_name)
	_timer = Timer.new()
	_timer.wait_time = 0.5
	_timer.timeout.connect(_on_tick)
	add_child(_timer)
	_timer.start()
	refresh()

func refresh() -> void:
	_sel = 0
	_clear()
	if _sb == null:
		_empty.visible = true
		return
	_empty.visible = false
	var mvp := ""
	if _sb.has_method("mvp"):
		mvp = str(_sb.mvp())
	for team in ["red", "blue"]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var score := 0
		if _sb.has_method("team_score"):
			score = int(_sb.team_score(team))
		var head := Label.new()
		head.text = ("RED" if team == "red" else "BLUE") + "  " + str(score)
		head.add_theme_color_override("font_color", RED if team == "red" else BLUE)
		head.add_theme_font_size_override("font_size", 28)
		col.add_child(head)
		var rows: Array = []
		if _sb.has_method("sorted_rows"):
			rows = _sb.sorted_rows(team)
		for r in rows:
			var name := str(r.get("name", ""))
			var k := int(r.get("kills", 0))
			var d := int(r.get("deaths", 0))
			var a := int(r.get("assists", 0))
			var ping: Variant = r.get("ping", -1)
			var ping_txt := "-"
			if ping != null and ping != -1:
				ping_txt = str(int(ping))
			var row := HBoxContainer.new()
			row.add_theme_stylebox_override("panel", _panel(name == _profile_name))
			var bar := ColorRect.new()
			bar.custom_minimum_size = Vector2(4, 0)
			bar.color = CYAN if name == _profile_name else Color(0, 0, 0, 0)
			row.add_child(bar)
			var lbl := Label.new()
			lbl.text = "%s  %d  %d  %d  %s" % [name, k, d, a, ping_txt]
			lbl.add_theme_color_override("font_color", TEXT)
			lbl.add_theme_font_size_override("font_size", 22)
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(lbl)
			if name == mvp:
				var star := Label.new()
				star.text = "*"
				star.add_theme_color_override("font_color", AMBER)
				star.add_theme_font_size_override("font_size", 22)
				row.add_child(star)
			col.add_child(row)
			_rows.append(row)
		_grid.add_child(col)

func _clear() -> void:
	for c in _grid.get_children():
		c.queue_free()
	_rows.clear()

func _panel(hi: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.12, 0.16, 0.9) if hi else PANEL
	return sb

func _on_tick() -> void:
	if visible:
		refresh()

func handle_action(action: String) -> bool:
	if action == "up" and _rows.size() > 0:
		_sel = (_sel - 1) % _rows.size()
		return true
	if action == "down" and _rows.size() > 0:
		_sel = (_sel + 1) % _rows.size()
		return true
	if action == "back":
		return false
	return false

func self_test() -> bool:
	refresh()
	return _empty.visible or _grid.get_child_count() > 0
