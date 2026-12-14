extends CanvasLayer
## KINETIC team score banner: top of screen red vs blue score, score limit bars and the round timer for mode_tdm.
## Wiring: add to main's PARTS ("res://scripts/match/team_score_banner.gd") or as a child of main when a match
## starts. It joins group "team_score_banner" and builds its UI in code.
## Sources, all found by group (including nodes added later):
##   "mode_tdm"     match_started(score_limit, time_limit), score_changed(team, score, scores),
##                  time_left_changed(seconds_left), match_won(team), match_draw(), match_ended(winner, scores)
##   "match_timer"  tick(seconds_left) as a fallback clock when no mode_tdm is running
##   "player"       meta "team" marks the local player's side with a small arrow
## It stays hidden until a match starts unless always_visible is on.

const RED := Color("#ff2a3a")
const BLUE := Color("#2a7bff")
const TEXT := Color(0.92, 0.95, 1.0)
const WARN := Color(1.0, 0.8, 0.2)
const TEAM_NAMES := {"red": "KESTREL", "blue": "BASTION"}

@export var always_visible := false
## The clock turns amber and blinks at or below this many seconds.
@export var low_time_seconds := 30.0
## Seconds the result line stays up after a match ends (0 keeps it).
@export var result_seconds := 8.0

var scores: Dictionary = {"red": 0, "blue": 0}
var score_limit := 0
var time_left := -1.0
var result_text := ""

var _root: Control
var _score_labels: Dictionary = {}
var _name_labels: Dictionary = {}
var _bars: Dictionary = {}
var _clock: Label
var _result: Label
var _you: Dictionary = {}
var _connected: Array[Object] = []
var _blink := 0.0
var _result_timer := 0.0


func _init() -> void:
	add_to_group("team_score_banner")
	layer = 5


func _ready() -> void:
	_build_ui()
	visible = always_visible
	connect_sources()
	get_tree().node_added.connect(_on_node_added)
	_redraw()


## Connects to every mode_tdm and match_timer node present now. Safe to call again.
func connect_sources() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("mode_tdm"):
		if _connected.has(n):
			continue
		_connected.append(n)
		_try_connect(n, "match_started", _on_match_started)
		_try_connect(n, "score_changed", _on_score_changed)
		_try_connect(n, "time_left_changed", _on_time_left)
		_try_connect(n, "match_won", _on_match_won)
		_try_connect(n, "match_draw", _on_match_draw)
		if bool(n.get("running")):
			_on_match_started(int(n.get("score_limit")), float(n.get("time_left")))
			var s: Variant = n.get("scores")
			if s is Dictionary:
				set_scores(int(s.get("red", 0)), int(s.get("blue", 0)))
	for n in get_tree().get_nodes_in_group("match_timer"):
		if not _connected.has(n):
			_connected.append(n)
			_try_connect(n, "tick", _on_timer_tick)


func set_scores(red: int, blue: int) -> void:
	scores = {"red": red, "blue": blue}
	_redraw()


func set_time_left(seconds: float) -> void:
	time_left = seconds
	_redraw()


## Shows the end of match line. winner is "red", "blue" or "" for a draw.
func show_result(winner: String) -> void:
	if winner == "red" or winner == "blue":
		result_text = "%s WINS" % TEAM_NAMES[winner]
	else:
		result_text = "DRAW"
	_result_timer = result_seconds
	visible = true
	_redraw()


## 75.4 seconds becomes "1:16" (rounded up so 0:00 only shows at the very end). Negative gives "--:--".
static func format_clock(seconds: float) -> String:
	if seconds < 0.0:
		return "--:--"
	var s := int(ceilf(seconds))
	return "%d:%02d" % [s / 60, s % 60]


func clock_text() -> String:
	return _clock.text if _clock != null else ""


func score_text(team: String) -> String:
	var l: Label = _score_labels.get(team)
	return l.text if l != null else ""


func _process(delta: float) -> void:
	_blink += delta
	if _clock != null and time_left >= 0.0 and time_left <= low_time_seconds:
		_clock.modulate.a = 0.55 + 0.45 * absf(sin(_blink * 4.0))
	elif _clock != null:
		_clock.modulate.a = 1.0
	if _result_timer > 0.0 and result_seconds > 0.0:
		_result_timer -= delta
		if _result_timer <= 0.0:
			result_text = ""
			_redraw()


func _redraw() -> void:
	if _clock == null:
		return
	for team in ["red", "blue"]:
		(_score_labels[team] as Label).text = str(int(scores.get(team, 0)))
		var bar := _bars[team] as ProgressBar
		bar.max_value = maxf(score_limit, 1.0)
		bar.value = float(scores.get(team, 0))
		bar.visible = score_limit > 0
	_clock.text = format_clock(time_left)
	_clock.add_theme_color_override("font_color", WARN if time_left >= 0.0 and time_left <= low_time_seconds else TEXT)
	_result.text = result_text
	_result.visible = result_text != ""
	var mine := _local_team()
	for team in ["red", "blue"]:
		(_you[team] as Label).visible = team == mine


func _local_team() -> String:
	if not is_inside_tree():
		return ""
	var p := get_tree().get_first_node_in_group("player")
	return str(p.get_meta("team", "")) if p != null else ""


func _try_connect(n: Object, sig: String, cb: Callable) -> void:
	if n.has_signal(sig) and not n.is_connected(sig, cb):
		n.connect(sig, cb)


func _on_match_started(limit: int = 0, seconds: float = -1.0) -> void:
	score_limit = limit
	time_left = seconds if seconds > 0.0 else -1.0
	scores = {"red": 0, "blue": 0}
	result_text = ""
	visible = true
	_redraw()


func _on_score_changed(team: String = "", score: int = 0, all_scores: Variant = null) -> void:
	if all_scores is Dictionary:
		set_scores(int(all_scores.get("red", 0)), int(all_scores.get("blue", 0)))
	elif team in ["red", "blue"]:
		scores[team] = score
		_redraw()


func _on_time_left(seconds: float) -> void:
	set_time_left(seconds)


func _on_timer_tick(seconds_left: Variant = 0) -> void:
	# match_timer is only the fallback clock: ignore it while a running mode_tdm drives the clock.
	for n in _connected:
		if is_instance_valid(n) and n.is_in_group("mode_tdm") and bool(n.get("running")):
			return
	visible = true
	set_time_left(float(seconds_left))


func _on_match_won(team: String) -> void:
	show_result(team)


func _on_match_draw() -> void:
	show_result("")


func _on_node_added(n: Node) -> void:
	if n.is_in_group("mode_tdm") or n.is_in_group("match_timer"):
		connect_sources.call_deferred()


func _build_ui() -> void:
	_root = Control.new()
	_root.name = "Banner"
	_root.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_root.position = Vector2(-220, 12)
	_root.size = Vector2(440, 90)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.03, 0.06, 0.72)
	bg.size = Vector2(440, 64)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	for team in ["red", "blue"]:
		var color: Color = RED if team == "red" else BLUE
		var x := 12.0 if team == "red" else 300.0
		var name_l := _label(TEAM_NAMES[team], 14, color)
		name_l.position = Vector2(x, 4)
		name_l.size = Vector2(128, 18)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if team == "red" else HORIZONTAL_ALIGNMENT_RIGHT
		_root.add_child(name_l)
		_name_labels[team] = name_l
		var score_l := _label("0", 30, color)
		score_l.position = Vector2(x, 18)
		score_l.size = Vector2(128, 36)
		score_l.horizontal_alignment = name_l.horizontal_alignment
		_root.add_child(score_l)
		_score_labels[team] = score_l
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.position = Vector2(x, 56)
		bar.size = Vector2(128, 5)
		bar.fill_mode = ProgressBar.FILL_BEGIN_TO_END if team == "red" else ProgressBar.FILL_END_TO_BEGIN
		var fill := StyleBoxFlat.new()
		fill.bg_color = color
		var back := StyleBoxFlat.new()
		back.bg_color = Color(color.r, color.g, color.b, 0.18)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", back)
		_root.add_child(bar)
		_bars[team] = bar
		var you := _label("YOU", 11, color)
		you.position = Vector2(x + (100.0 if team == "red" else 0.0), 4)
		_root.add_child(you)
		_you[team] = you
	_clock = _label("--:--", 32, TEXT)
	_clock.position = Vector2(150, 12)
	_clock.size = Vector2(140, 40)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_clock)
	_result = _label("", 26, TEXT)
	_result.position = Vector2(0, 66)
	_result.size = Vector2(440, 30)
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.add_child(_result)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l
