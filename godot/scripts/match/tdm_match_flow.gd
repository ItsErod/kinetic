extends Node
## Team deathmatch flow against bots, start to finish. Group "tdm_match_flow".
## begin_match(difficulty) -> countdown 3, 2, 1 -> bot_manager.start_match -> first to SCORE_LIMIT kills or
## TIME_LIMIT seconds -> bots frozen, results overlay -> back_to_hub() stops the match and respawns the player.
## Kills are counted here from the died(runner, killer) signals of the player and every bot (authoritative),
## and mirrored into a "mode_tdm" node (Duet, used for the team score banner), match_state and match_timer
## when those exist. Respawns: player and bots both wait 3 seconds (Tuning.RESPAWN_DELAY, BOT_RESPAWN_DELAY).
## While a match runs and the tablet is lowered, holding the tablet key shows the scoreboard.
## User arg --tdm (or --tdm=easy|normal|hard) jumps straight into a match.

signal flow_state_changed(state: int)
signal match_finished(result: Dictionary)

enum FlowState { IDLE, COUNTDOWN, LIVE, RESULTS }

const SCORE_LIMIT := 30
const TIME_LIMIT := 600.0
const COUNTDOWN := 3
const PER_TEAM := 5
const PLAYER_TEAM := "blue"
const HOLD_SCOREBOARD := 0.25
const DIFFICULTY_NAMES := ["easy", "normal", "hard"]
const DIFFICULTY_VALUES := [0.2, 0.5, 0.8]
const MODE_TDM_PATH := "res://scripts/game/mode_tdm.gd"
const BANNER_PATH := "res://scripts/match/team_score_banner.gd"
const RESULTS_PATH := "res://scripts/match/match_results.gd"
const RESULTS_FILE := "user://last_tdm_result.json"
const RED := Color("#ff2a3a")
const BLUE := Color("#2a7bff")
const TEXT := Color(0.92, 0.95, 1.0)

var state: int = FlowState.IDLE
var difficulty_index := 1
var scores := {"red": 0, "blue": 0}
var time_left := TIME_LIMIT
var elapsed := 0.0
var player_kills := 0
var player_deaths := 0
var last_result: Dictionary = {}
var results_model: RefCounted = null

var _countdown_t := 0.0
var _tab_held := 0.0
var _hooked: Array = []
var _mode_tdm: Node = null
var _own_mode_tdm := false
var _banner: Node = null

var _layer: CanvasLayer
var _center: Label
var _fallback_score: Label
var _overlay: Control
var _overlay_text: Label
var _back_btn: Button


func _init() -> void:
	add_to_group("tdm_match_flow")


func _ready() -> void:
	_register_actions()
	_build_ui()
	var diff := _cmdline_tdm()
	if diff >= 0:
		difficulty_index = diff
		_start_from_cmdline.call_deferred()


# ---------------------------------------------------------------- public API

func difficulty_name() -> String:
	return str(DIFFICULTY_NAMES[difficulty_index])


func difficulty_value() -> float:
	return float(DIFFICULTY_VALUES[difficulty_index])


func cycle_difficulty() -> void:
	if state != FlowState.IDLE:
		return
	difficulty_index = (difficulty_index + 1) % DIFFICULTY_VALUES.size()


func is_running() -> bool:
	return state == FlowState.COUNTDOWN or state == FlowState.LIVE


func is_active() -> bool:
	return state != FlowState.IDLE


## Starts a match. difficulty < 0 keeps the selected one, else it is 0..1 and snaps to the nearest preset.
func begin_match(difficulty: float = -1.0) -> void:
	if not is_inside_tree():
		return
	if difficulty >= 0.0:
		var best := 0
		for i in range(DIFFICULTY_VALUES.size()):
			if absf(float(DIFFICULTY_VALUES[i]) - difficulty) < absf(float(DIFFICULTY_VALUES[best]) - difficulty):
				best = i
		difficulty_index = best
	_end_cleanup()
	var bm := _bot_manager()
	if bm != null and bm.has_method("start_match"):
		bm.call("start_match", PER_TEAM, PLAYER_TEAM, difficulty_value())
	scores = {"red": 0, "blue": 0}
	time_left = TIME_LIMIT
	elapsed = 0.0
	player_kills = 0
	player_deaths = 0
	last_result = {}
	_hooked.clear()
	_setup_results_model()
	_hook_deaths()
	_set_bots_frozen(true)
	_countdown_t = float(COUNTDOWN)
	_set_state(FlowState.COUNTDOWN)
	_center.visible = true
	_center.text = str(COUNTDOWN)


## Leaves the match: stops bots, hides the results and puts the player back at the hub spawn.
func back_to_hub() -> void:
	_set_player_frozen(false)
	var bm := _bot_manager()
	if bm != null and bm.has_method("stop_match"):
		bm.call("stop_match")
	_end_cleanup()
	_overlay.visible = false
	_center.visible = false
	_fallback_score.visible = false
	_set_state(FlowState.IDLE)
	_respawn_player_in_hub()
	if DisplayServer.get_name() != "headless":
		QuietMode.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func status_line() -> String:
	match state:
		FlowState.COUNTDOWN:
			return "TDM STARTING %d" % ceili(_countdown_t)
		FlowState.LIVE:
			return "TDM RED %d  BLUE %d  %s" % [scores["red"], scores["blue"], _fmt_time(time_left)]
		FlowState.RESULTS:
			return "TDM OVER  ENTER back to hub"
	return ""


# ---------------------------------------------------------------- loop

func _process(delta: float) -> void:
	match state:
		FlowState.COUNTDOWN:
			_countdown_t -= delta
			if _countdown_t <= 0.0:
				_go_live()
			else:
				_center.text = str(ceili(_countdown_t))
		FlowState.LIVE:
			elapsed += delta
			time_left = maxf(0.0, TIME_LIMIT - elapsed)
			_hook_deaths()
			if _mode_tdm != null and is_instance_valid(_mode_tdm) and _mode_tdm.has_method("set_time_left"):
				_mode_tdm.call("set_time_left", time_left)
			_update_fallback_score()
			if _center.visible and elapsed > 1.0:
				_center.visible = false
			if time_left <= 0.0:
				_finish(_leader())
		FlowState.RESULTS:
			if InputMap.has_action("range_start") and Input.is_action_just_pressed("range_start"):
				back_to_hub()
	_update_scoreboard_hold(delta)


func _go_live() -> void:
	_set_state(FlowState.LIVE)
	_center.text = "FIGHT"
	_set_bots_frozen(false)
	_start_rule_nodes()
	_update_fallback_score()


func _update_scoreboard_hold(delta: float) -> void:
	var sb := get_tree().get_first_node_in_group("scoreboard_ui")
	if sb == null:
		sb = _find_scoreboard()
	if not InputMap.has_action("tablet"):
		return
	if is_running() and Input.is_action_pressed("tablet") and not _tablet_raised():
		_tab_held += delta
	else:
		_tab_held = 0.0
	if sb != null and _tab_held >= HOLD_SCOREBOARD:
		if sb.has_method("set_rows"):
			var rows := _team_rows()
			sb.call("set_rows", rows["red"], rows["blue"])
		sb.set("visible", true)


## True while the tablet key has been held long enough to count as a scoreboard hold (wrist_tablet asks).
func scoreboard_hold_active() -> bool:
	return _tab_held >= HOLD_SCOREBOARD


# ---------------------------------------------------------------- kills

func _hook_deaths() -> void:
	var nodes: Array = []
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		nodes.append(player)
	var bm := _bot_manager()
	if bm != null and "bots" in bm:
		for b in bm.get("bots"):
			if is_instance_valid(b):
				nodes.append(b)
	for n in nodes:
		if _hooked.has(n) or not n.has_signal("died"):
			continue
		_hooked.append(n)
		var c := Callable(self, "_on_died")
		if not n.is_connected("died", c):
			n.connect("died", c)
		if results_model != null and results_model.has_method("add_player"):
			results_model.call("add_player", _name_of(n), _team_of(n))


func _on_died(victim: Variant = null, killer: Variant = null) -> void:
	if state != FlowState.LIVE:
		return
	var v: Node = victim as Node if victim is Node and is_instance_valid(victim) else null
	var k: Node = killer as Node if killer is Node and is_instance_valid(killer) else null
	if v == null:
		return
	if v.is_in_group("player"):
		player_deaths += 1
	if k != null and k.is_in_group("player") and k != v:
		player_kills += 1
	if results_model != null and results_model.has_method("record_kill"):
		results_model.call("record_kill", _name_of(k) if k != null else "World", _name_of(v))
	var kt := _team_of(k) if k != null else ""
	var vt := _team_of(v)
	if k != null and k != v and kt in scores and kt != vt:
		scores[kt] = int(scores[kt]) + 1
		_sync_rule_nodes(kt)
		if int(scores[kt]) >= SCORE_LIMIT:
			_finish(kt)


func _leader() -> String:
	if scores["red"] == scores["blue"]:
		return ""
	return "red" if scores["red"] > scores["blue"] else "blue"


# ---------------------------------------------------------------- rule nodes (all optional)

func _start_rule_nodes() -> void:
	_mode_tdm = get_tree().get_first_node_in_group("mode_tdm")
	_own_mode_tdm = false
	if _mode_tdm == null and ResourceLoader.exists(MODE_TDM_PATH) and ResourceLoader.exists(BANNER_PATH):
		var s = load(MODE_TDM_PATH)
		if s != null:
			_mode_tdm = s.new()
			_mode_tdm.name = "TdmRules"
			add_child(_mode_tdm)
			_own_mode_tdm = true
	if _mode_tdm != null:
		# This flow owns the clock and the score limit; mode_tdm only mirrors them for the banner.
		if "use_internal_clock" in _mode_tdm:
			_mode_tdm.set("use_internal_clock", false)
		if "score_limit" in _mode_tdm:
			_mode_tdm.set("score_limit", 0)
		if "time_limit" in _mode_tdm:
			_mode_tdm.set("time_limit", TIME_LIMIT)
	if _banner == null or not is_instance_valid(_banner):
		_banner = get_tree().get_first_node_in_group("team_score_banner")
		if _banner == null and ResourceLoader.exists(BANNER_PATH) and _mode_tdm != null:
			var bs = load(BANNER_PATH)
			if bs != null:
				_banner = bs.new()
				_banner.name = "TdmScoreBanner"
				add_child(_banner)
	if _banner != null and _banner.has_method("connect_sources"):
		_banner.call("connect_sources")
	if _mode_tdm != null:
		if _mode_tdm.has_method("start_match"):
			_mode_tdm.call("start_match")
		if _mode_tdm.has_signal("match_started"):
			# mode_tdm runs without its own limit; the banner shows the real one.
			_mode_tdm.emit_signal("match_started", SCORE_LIMIT, TIME_LIMIT)
	if _banner != null and _mode_tdm != null:
		_banner.set("visible", true)
	_fallback_score.visible = _banner == null or _mode_tdm == null

	var ms := get_tree().get_first_node_in_group("match_state")
	if ms != null:
		if "warmup_time" in ms:
			ms.set("warmup_time", 0.0)
		if "match_time" in ms:
			ms.set("match_time", TIME_LIMIT)
		if ms.has_method("start"):
			ms.call("start")
	var mt := get_tree().get_first_node_in_group("match_timer")
	if mt != null:
		if "round_seconds" in mt:
			mt.set("round_seconds", TIME_LIMIT)
		if mt.has_method("start"):
			mt.call("start")


func _sync_rule_nodes(team: String) -> void:
	if _mode_tdm != null and is_instance_valid(_mode_tdm) and "scores" in _mode_tdm:
		_mode_tdm.set("scores", scores.duplicate())
		if _mode_tdm.has_signal("score_changed"):
			_mode_tdm.emit_signal("score_changed", team, int(scores[team]), scores.duplicate())
	var ms := get_tree().get_first_node_in_group("match_state")
	if ms != null and ms.has_method("add_score"):
		ms.call("add_score", team, 1)


func _stop_rule_nodes(winner: String) -> void:
	if _mode_tdm != null and is_instance_valid(_mode_tdm):
		if "scores" in _mode_tdm:
			_mode_tdm.set("scores", scores.duplicate())
		if _mode_tdm.has_method("time_up"):
			_mode_tdm.call("time_up")
	var ms := get_tree().get_first_node_in_group("match_state")
	if ms != null and ms.has_method("force_end"):
		ms.call("force_end", winner if winner != "" else "draw")
	var mt := get_tree().get_first_node_in_group("match_timer")
	if mt != null and mt.has_method("stop"):
		mt.call("stop")


func _end_cleanup() -> void:
	if _own_mode_tdm and _mode_tdm != null and is_instance_valid(_mode_tdm):
		_mode_tdm.queue_free()
	_mode_tdm = null
	_own_mode_tdm = false
	if _banner != null and is_instance_valid(_banner) and _banner.get_parent() == self:
		_banner.queue_free()
		_banner = null
	for n in _hooked:
		if is_instance_valid(n):
			var c := Callable(self, "_on_died")
			if n.is_connected("died", c):
				n.disconnect("died", c)
	_hooked.clear()


# ---------------------------------------------------------------- end of match

func _finish(winner: String) -> void:
	if state != FlowState.LIVE:
		return
	_set_state(FlowState.RESULTS)
	_set_bots_frozen(true)
	_set_player_frozen(true)
	_stop_rule_nodes(winner)
	var best := _best_bot()
	last_result = {
		"winner": winner,
		"scores": scores.duplicate(),
		"player_team": PLAYER_TEAM,
		"kills": player_kills,
		"deaths": player_deaths,
		"best_bot": best.get("name", "-"),
		"best_bot_kills": int(best.get("kills", 0)),
		"time": elapsed,
		"difficulty": difficulty_name(),
	}
	_store_result(winner)
	_show_results()
	match_finished.emit(last_result.duplicate(true))


func _show_results() -> void:
	var w := str(last_result.get("winner", ""))
	var head := "DRAW"
	if w != "":
		head = ("VICTORY" if w == PLAYER_TEAM else "DEFEAT") + "  %s TEAM WINS" % w.to_upper()
	_overlay_text.text = "%s\nRED %d  -  BLUE %d\n\nYOU  %d kills  %d deaths\nBEST BOT  %s (%d kills)\nTIME  %s   DIFFICULTY %s" % [
		head, scores["red"], scores["blue"], player_kills, player_deaths,
		str(last_result["best_bot"]), int(last_result["best_bot_kills"]), _fmt_time(elapsed),
		difficulty_name().to_upper()]
	_overlay.visible = true
	_center.visible = false
	if DisplayServer.get_name() != "headless":
		QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_back_btn.grab_focus.call_deferred()


func results_text() -> String:
	if _overlay_text == null or last_result.is_empty():
		return ""
	return _overlay_text.text


func _best_bot() -> Dictionary:
	var bm := _bot_manager()
	if bm == null or not bm.has_method("get_scores"):
		return {}
	var player := get_tree().get_first_node_in_group("player")
	var pname := _name_of(player) if player != null else ""
	var all: Dictionary = bm.call("get_scores")
	var best := {}
	for cs in all:
		if str(cs) == pname or str(cs) == "World":
			continue
		var k := int(all[cs].get("kills", 0))
		if best.is_empty() or k > int(best["kills"]):
			best = {"name": str(cs), "kills": k}
	return best


func _setup_results_model() -> void:
	results_model = null
	if not ResourceLoader.exists(RESULTS_PATH):
		return
	var s = load(RESULTS_PATH)
	if s != null:
		results_model = s.new()


func _store_result(winner: String) -> void:
	if results_model == null:
		return
	if "duration" in results_model:
		results_model.set("duration", elapsed)
	if results_model.has_method("finalize"):
		results_model.call("finalize", winner)
	if "team_scores" in results_model:
		results_model.set("team_scores", {"red": float(scores["red"]), "blue": float(scores["blue"])})
	if results_model.has_method("to_dict"):
		var f := FileAccess.open(RESULTS_FILE, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(results_model.call("to_dict")))
			f.close()


# ---------------------------------------------------------------- helpers

func _set_state(s: int) -> void:
	state = s
	flow_state_changed.emit(s)


func _bot_manager() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("bot_manager")


func _set_bots_frozen(on: bool) -> void:
	var bm := _bot_manager()
	if bm == null or not ("bots" in bm):
		return
	for b in bm.get("bots"):
		if is_instance_valid(b):
			b.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _set_player_frozen(on: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		player.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


func _respawn_player_in_hub() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if player.has_method("respawn"):
		player.call("respawn")
	var spawns := get_tree().get_nodes_in_group("player_spawn")
	if spawns.size() > 0 and spawns[0] is Node3D and player is Node3D:
		player.global_position = (spawns[0] as Node3D).global_position
		if "velocity" in player:
			player.set("velocity", Vector3.ZERO)


func _tablet_raised() -> bool:
	for n in get_tree().get_nodes_in_group("wrist_tablet"):
		if bool(n.get("raised")):
			return true
	return false


func _find_scoreboard() -> Node:
	var main := get_parent()
	if main == null:
		return null
	var sb := main.get_node_or_null("Scoreboard")
	if sb != null and sb.has_method("set_rows"):
		sb.add_to_group("scoreboard_ui")
		return sb
	return null


func _team_rows() -> Dictionary:
	var out := {"red": [], "blue": []}
	var bm := _bot_manager()
	if bm == null or not bm.has_method("get_scores"):
		return out
	var all: Dictionary = bm.call("get_scores")
	var teams := {}
	for n in _hooked:
		if is_instance_valid(n):
			teams[_name_of(n)] = _team_of(n)
	for cs in all:
		var t := str(teams.get(str(cs), ""))
		if t in out:
			out[t].append({"name": str(cs), "kills": int(all[cs].get("kills", 0)), "deaths": int(all[cs].get("deaths", 0))})
	for t in out:
		out[t].sort_custom(func(a, b): return int(a["kills"]) > int(b["kills"]))
	return out


func _name_of(n: Node) -> String:
	if n == null or not is_instance_valid(n):
		return "World"
	if n.has_meta("callsign"):
		return str(n.get_meta("callsign"))
	if n.is_in_group("player"):
		return str(n.get_meta("display_name", "Player"))
	return str(n.name)


func _team_of(n: Node) -> String:
	if n == null:
		return ""
	if n.has_meta("team"):
		return str(n.get_meta("team"))
	var t: Variant = n.get("team")
	if t is String or t is StringName:
		return str(t)
	return ""


func _fmt_time(seconds: float) -> String:
	var s := maxi(0, ceili(seconds))
	return "%d:%02d" % [s / 60, s % 60]


func _update_fallback_score() -> void:
	if not _fallback_score.visible:
		return
	_fallback_score.text = "RED %d   %s   %d BLUE" % [scores["red"], _fmt_time(time_left), scores["blue"]]


func _cmdline_tdm() -> int:
	for a in OS.get_cmdline_user_args():
		var s := str(a)
		if s == "--tdm":
			return 1
		if s.begins_with("--tdm="):
			var i := DIFFICULTY_NAMES.find(s.trim_prefix("--tdm=").to_lower())
			return i if i >= 0 else 1
	return -1


func _start_from_cmdline() -> void:
	# Hub parts build in _ready; wait a few frames so spawns, player and bot_manager exist.
	for i in range(3):
		if not is_inside_tree():
			return
		await get_tree().process_frame
	if is_inside_tree():
		begin_match()


func _register_actions() -> void:
	if not InputMap.has_action("range_start"):
		InputMap.add_action("range_start")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_ENTER
		InputMap.action_add_event("range_start", ev)


func _build_ui() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)

	_center = Label.new()
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_center.add_theme_font_size_override("font_size", 120)
	_center.add_theme_color_override("font_color", TEXT)
	_center.add_theme_color_override("font_outline_color", Color.BLACK)
	_center.add_theme_constant_override("outline_size", 10)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center.visible = false
	_layer.add_child(_center)

	_fallback_score = Label.new()
	_fallback_score.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_fallback_score.offset_left = -220.0
	_fallback_score.offset_right = 220.0
	_fallback_score.offset_top = 70.0
	_fallback_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fallback_score.add_theme_font_size_override("font_size", 30)
	_fallback_score.add_theme_color_override("font_color", TEXT)
	_fallback_score.add_theme_color_override("font_outline_color", Color.BLACK)
	_fallback_score.add_theme_constant_override("outline_size", 6)
	_fallback_score.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fallback_score.visible = false
	_layer.add_child(_fallback_score)

	_overlay = ColorRect.new()
	(_overlay as ColorRect).color = Color(0.01, 0.02, 0.04, 0.82)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	_layer.add_child(_overlay)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -330.0
	box.offset_right = 330.0
	box.offset_top = -200.0
	box.offset_bottom = 200.0
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 24)
	_overlay.add_child(box)

	var title := Label.new()
	title.text = "TEAM DEATHMATCH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", BLUE)
	box.add_child(title)

	_overlay_text = Label.new()
	_overlay_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_text.add_theme_font_size_override("font_size", 28)
	_overlay_text.add_theme_color_override("font_color", TEXT)
	box.add_child(_overlay_text)

	_back_btn = Button.new()
	_back_btn.text = "Back to hub"
	_back_btn.custom_minimum_size = Vector2(260, 56)
	_back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_btn.add_theme_font_size_override("font_size", 28)
	_back_btn.pressed.connect(back_to_hub)
	box.add_child(_back_btn)
