extends Node
## KINETIC team deathmatch rules: kills score for the killer's team, first to score_limit wins,
## and when time runs out the higher score wins or the match is a draw.
## Wiring: add as a child of main when a TDM match starts (or instance it from a match scene).
## It joins groups "game_mode" and "mode_tdm". Call start_match() to begin.
##
## Time limit hookup: with use_internal_clock on (default) it counts down itself and emits time_left_changed
## once per whole second. Turn it off to drive the clock from outside with set_time_left() or time_up(),
## or by emitting "match_time_up" on any node in group "game_events".
## Kills come in through register_kill(killer, victim), or through a "kill" or "player_killed" signal
## (killer, victim, ...) on any node in group "game_events". A node's team is its meta "team",
## else a "team" property, else its team_red or team_blue group.

signal match_started(score_limit: int, time_limit: float)
signal score_changed(team: String, score: int, scores: Dictionary)
signal time_left_changed(seconds_left: float)
signal match_won(team: String)
signal match_draw()
## Fired after match_won or match_draw. winner is "" for a draw.
signal match_ended(winner: String, scores: Dictionary)

const TEAMS: Array[String] = ["red", "blue"]
const KILL_SIGNALS: Array[String] = ["kill", "player_killed"]

@export var score_limit := 50
## Seconds. 0 or less means no time limit.
@export var time_limit := 600.0
@export var points_per_kill := 1
## Points taken from a team when one of its members kills a teammate or themselves. Scores never go below 0.
@export var teamkill_penalty := 0
@export var use_internal_clock := true

var scores: Dictionary = {"red": 0, "blue": 0}
var time_left := 0.0
var running := false
var ended := false
var winner := ""

var _last_whole_second := -1


func _init() -> void:
	add_to_group("game_mode")
	add_to_group("mode_tdm")


func _ready() -> void:
	connect_game_events()
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _process(delta: float) -> void:
	if running and use_internal_clock:
		advance(delta)


## Connects kill and time-up signals on nodes in group "game_events". Safe to call again.
func connect_game_events() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("game_events"):
		for s in KILL_SIGNALS:
			if n.has_signal(s) and not n.is_connected(s, _on_kill_event):
				n.connect(s, _on_kill_event)
		if n.has_signal("match_time_up") and not n.is_connected("match_time_up", _on_time_up_event):
			n.connect("match_time_up", _on_time_up_event)


func start_match() -> void:
	scores = {"red": 0, "blue": 0}
	time_left = time_limit
	running = true
	ended = false
	winner = ""
	_last_whole_second = -1
	match_started.emit(score_limit, time_limit)
	for t in TEAMS:
		score_changed.emit(t, 0, scores.duplicate())
	if has_time_limit():
		_emit_time()


func has_time_limit() -> bool:
	return time_limit > 0.0


static func team_of(node: Node) -> String:
	if node == null:
		return ""
	if node.has_meta("team"):
		return str(node.get_meta("team"))
	var t: Variant = node.get("team")
	if t is String or t is StringName:
		return str(t)
	if node.is_in_group("team_red"):
		return "red"
	if node.is_in_group("team_blue"):
		return "blue"
	return ""


## Scores a kill. Enemy kills give points_per_kill to the killer's team. A teamkill or suicide applies
## teamkill_penalty to the victim's team. Returns the team whose score changed, or "".
func register_kill(killer: Node, victim: Node) -> String:
	if not running or ended:
		return ""
	var kt := team_of(killer)
	var vt := team_of(victim)
	if kt in TEAMS and vt != kt and killer != victim:
		return kt if add_score(kt, points_per_kill) else ""
	var penalised := vt if vt in TEAMS else kt
	if penalised in TEAMS and teamkill_penalty > 0:
		return penalised if add_score(penalised, -teamkill_penalty) else ""
	return ""


## Changes a team's score. Returns true when the score actually changed.
func add_score(team: String, amount: int) -> bool:
	if not running or ended or not (team in TEAMS) or amount == 0:
		return false
	var new_score := maxi(0, int(scores[team]) + amount)
	if new_score == scores[team]:
		return false
	scores[team] = new_score
	score_changed.emit(team, new_score, scores.duplicate())
	if score_limit > 0 and new_score >= score_limit:
		_finish(team)
	return true


## Advances the clock by delta seconds. Called by _process when use_internal_clock is on.
func advance(delta: float) -> void:
	if not running or ended or not has_time_limit():
		return
	set_time_left(time_left - delta)


## Sets the remaining time from an outside clock. Reaching 0 ends the match.
func set_time_left(seconds: float) -> void:
	if not running or ended:
		return
	time_left = maxf(0.0, seconds)
	_emit_time()
	if time_left <= 0.0:
		time_up()


## Ends the match on time: the higher score wins, equal scores are a draw.
func time_up() -> void:
	if not running or ended:
		return
	time_left = 0.0
	if scores["red"] > scores["blue"]:
		_finish("red")
	elif scores["blue"] > scores["red"]:
		_finish("blue")
	else:
		_finish("")


func leading_team() -> String:
	if scores["red"] == scores["blue"]:
		return ""
	return "red" if scores["red"] > scores["blue"] else "blue"


func _finish(team: String) -> void:
	ended = true
	running = false
	winner = team
	if team == "":
		match_draw.emit()
	else:
		match_won.emit(team)
	match_ended.emit(team, scores.duplicate())


func _emit_time() -> void:
	var whole := ceili(time_left)
	if whole != _last_whole_second:
		_last_whole_second = whole
		time_left_changed.emit(time_left)


func _on_kill_event(killer: Variant = null, victim: Variant = null, _a: Variant = null, _b: Variant = null) -> void:
	register_kill(killer as Node if killer is Node else null, victim as Node if victim is Node else null)


func _on_time_up_event(_a: Variant = null, _b: Variant = null) -> void:
	time_up()


func _on_node_added(n: Node) -> void:
	# A game_events node may join its group in _ready, so check once it is ready.
	if n.is_node_ready():
		_check_new_node(n)
	else:
		n.ready.connect(_check_new_node.bind(n), CONNECT_ONE_SHOT)


func _check_new_node(n: Node) -> void:
	if is_instance_valid(n) and n.is_in_group("game_events"):
		connect_game_events()
