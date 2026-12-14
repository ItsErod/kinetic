## Autoload or child of root; group "killstreaks". Tracks killstreaks, multikills, headshots, first blood.
extends Node

signal streak_changed(killer: String, count: int)
signal streak_announced(killer: String, text: String)
signal first_blood(killer: String)

const STREAKS: Array = [
	[3, "TRIPLE"],
	[5, "UNSTOPPABLE"],
	[7, "RAMPAGE"],
	[10, "LEGEND"],
]
const MULTIS: Array = [
	[2, "DOUBLE KILL"],
	[3, "TRIPLE KILL"],
]
const MULTI_WINDOW: float = 3.0

var _streaks: Dictionary = {}
var _headshots: Dictionary = {}
var _recent: Dictionary = {}
var _first_blood_done: bool = false
var _connected: Array = []
var _scan_timer: float = 0.0

func _ready() -> void:
	add_to_group("killstreaks")
	_scan_timer = 0.0
	_rescan()

func _process(delta: float) -> void:
	_scan_timer += delta
	if _scan_timer >= 1.0:
		_scan_timer = 0.0
		_rescan()

func _rescan() -> void:
	for n in get_tree().get_nodes_in_group("game_events"):
		_try_connect(n)

func _try_connect(n: Node) -> void:
	if n == null:
		return
	if n.has_signal("kill") and not _is_connected(n, "kill"):
		n.kill.connect(_on_kill)
		_connected.append(n)
	if n.has_signal("player_killed") and not _is_connected(n, "player_killed"):
		n.player_killed.connect(_on_player_killed)
		_connected.append(n)
	if n.has_signal("match_started") and not _is_connected(n, "match_started"):
		n.match_started.connect(_on_match_started)
		_connected.append(n)

func _is_connected(n: Node, sig: String) -> bool:
	for c in _connected:
		if c == n:
			return true
	return false

func _on_kill(killer, victim, headshot) -> void:
	_handle_kill(_key_of(killer), _key_of(victim), _truthy(headshot))

func _on_player_killed(killer, victim) -> void:
	_handle_kill(_key_of(killer), _key_of(victim), false)

func _on_match_started() -> void:
	reset()

func _key_of(v) -> String:
	if v == null:
		return ""
	if v is Node:
		return v.name
	if v is String:
		return v
	return str(v)

func _truthy(v) -> bool:
	if v is bool:
		return v
	if v is int:
		return v != 0
	if v is float:
		return v != 0.0
	if v is String:
		return v.to_lower() in ["true", "1", "yes", "headshot", "hs"]
	return false

func _handle_kill(killer: String, victim: String, headshot: bool) -> void:
	if killer.is_empty():
		return
	if killer == victim:
		return
	if not _first_blood_done:
		_first_blood_done = true
		first_blood.emit(killer)
	var now: float = Time.get_ticks_msec() / 1000.0
	_streaks[killer] = int(_streaks.get(killer, 0)) + 1
	if headshot:
		_headshots[killer] = int(_headshots.get(killer, 0)) + 1
	_recent[killer] = _prune(_recent.get(killer, []), now)
	_recent[killer].append(now)
	var count: int = int(_streaks[killer])
	streak_changed.emit(killer, count)
	for s in STREAKS:
		if count == int(s[0]):
			streak_announced.emit(killer, str(s[1]))
	var mcount: int = int(_recent[killer].size())
	for m in MULTIS:
		if mcount == int(m[0]):
			streak_announced.emit(killer, str(m[1]))
	_victim_died(victim)

func _victim_died(victim: String) -> void:
	if victim.is_empty():
		return
	_streaks[victim] = 0
	_recent[victim] = []
	streak_changed.emit(victim, 0)

func _prune(arr: Array, now: float) -> Array:
	var out: Array = []
	for t in arr:
		if now - float(t) <= MULTI_WINDOW:
			out.append(t)
	return out

func get_streak(who) -> int:
	return int(_streaks.get(_key_of(who), 0))

func get_headshots(who) -> int:
	return int(_headshots.get(_key_of(who), 0))

func reset() -> void:
	_streaks.clear()
	_headshots.clear()
	_recent.clear()
	_first_blood_done = false
