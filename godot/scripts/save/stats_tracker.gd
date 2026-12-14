extends Node
## KINETIC stats: lifetime and per-match counters for the local player (kills, deaths, headshots, shots fired
## and hit, accuracy, wall run distance, slides, mantles, matches played).
## Wiring: autoload named StatsTracker (or a child of main). It joins group "stats_tracker".
## It listens to these signals on every node in group "game_events", including nodes added later.
## The first argument is the actor; when it is null the event is taken to be the local player's.
##   kill / player_killed (killer, victim, headshot = false)
##   weapon_fired (shooter)            shot_hit (shooter, target = null, headshot = false)
##   wall_run_ended (runner, meters)   wall_run_distance (runner, meters)
##   slide_started (runner)            mantle_started / mantled (runner)
##   match_started ()                  match_ended (winner = "", ...)
## When a node in group "profile_store" exists, lifetime stats load from and save to its "stats" section.

signal stats_changed(key: String, match_value: float, lifetime_value: float)
signal match_stats_finalized(match_stats: Dictionary)

const KEYS: Array[String] = [
	"kills", "deaths", "headshots", "shots_fired", "shots_hit",
	"wallrun_distance", "slides", "mantles", "matches_played",
]
const SECTION := "stats"

## Save lifetime stats through profile_store when a match ends.
@export var save_on_match_end := true

var lifetime: Dictionary = {}
var match_stats: Dictionary = {}
var in_match := false


func _init() -> void:
	add_to_group("stats_tracker")
	lifetime = blank()
	match_stats = blank()


func _ready() -> void:
	load_from_profile()
	connect_game_events()
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


static func blank() -> Dictionary:
	var d := {}
	for k in KEYS:
		d[k] = 0.0 if k == "wallrun_distance" else 0
	return d


static func accuracy_of(stats: Dictionary) -> float:
	var fired := float(stats.get("shots_fired", 0))
	if fired <= 0.0:
		return 0.0
	return clampf(float(stats.get("shots_hit", 0)) / fired, 0.0, 1.0)


static func kd_of(stats: Dictionary) -> float:
	var deaths := float(stats.get("deaths", 0))
	var kills := float(stats.get("kills", 0))
	return kills if deaths <= 0.0 else kills / deaths


func accuracy(lifetime_stats := false) -> float:
	return accuracy_of(lifetime if lifetime_stats else match_stats)


## Connects to the known event signals on every node in group "game_events". Safe to call again.
func connect_game_events() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("game_events"):
		_connect_node(n)


func begin_match() -> void:
	match_stats = blank()
	in_match = true


## Closes the match: counts it, emits match_stats_finalized and saves when save_on_match_end is on.
func end_match() -> void:
	if not in_match:
		return
	in_match = false
	_add("matches_played", 1, false)
	var summary := match_stats.duplicate()
	summary["accuracy"] = accuracy_of(match_stats)
	match_stats_finalized.emit(summary)
	if save_on_match_end:
		save_to_profile()


## Adds to a stat in both the current match and lifetime totals. Unknown keys are ignored.
func add(key: String, amount: float = 1.0) -> void:
	_add(key, amount, true)


func get_stat(key: String, lifetime_stats := false) -> float:
	return float((lifetime if lifetime_stats else match_stats).get(key, 0))


func reset_lifetime() -> void:
	lifetime = blank()


func load_from_profile() -> bool:
	var store := _profile_store()
	if store == null or not store.has_method("get_section"):
		return false
	var saved: Dictionary = store.call("get_section", SECTION)
	for k in KEYS:
		if saved.has(k) and (saved[k] is float or saved[k] is int):
			lifetime[k] = float(saved[k]) if k == "wallrun_distance" else int(saved[k])
	return true


## Writes lifetime stats into profile_store's "stats" section and asks it to save. False when absent.
func save_to_profile() -> bool:
	var store := _profile_store()
	if store == null or not store.has_method("set_section"):
		return false
	var out := lifetime.duplicate()
	out["accuracy"] = accuracy_of(lifetime)
	store.call("set_section", SECTION, out)
	if store.has_method("save_profile"):
		return bool(store.call("save_profile"))
	return true


func _add(key: String, amount: float, to_match: bool) -> void:
	if not lifetime.has(key) or amount == 0.0:
		return
	var is_float := key == "wallrun_distance"
	var a: Variant = amount if is_float else int(amount)
	if to_match:
		match_stats[key] = match_stats.get(key, 0) + a
	lifetime[key] = lifetime.get(key, 0) + a
	stats_changed.emit(key, float(match_stats.get(key, 0)), float(lifetime[key]))


func _profile_store() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("profile_store")


func _is_local(actor: Variant) -> bool:
	if actor == null:
		return true
	if not (actor is Node) or not is_instance_valid(actor):
		return false
	return (actor as Node).is_in_group("player")


func _connect_node(n: Node) -> void:
	var table := {
		"kill": _on_kill, "player_killed": _on_kill,
		"weapon_fired": _on_fired, "shot_hit": _on_hit,
		"wall_run_ended": _on_wall_run, "wall_run_distance": _on_wall_run,
		"slide_started": _on_slide, "mantle_started": _on_mantle, "mantled": _on_mantle,
		"match_started": _on_match_started, "match_ended": _on_match_ended,
	}
	for sig in table:
		if n.has_signal(sig) and not n.is_connected(sig, table[sig]):
			n.connect(sig, table[sig])


func _on_node_added(n: Node) -> void:
	# Groups set in _ready are not there yet, so check once the node is ready.
	if not n.is_node_ready():
		n.ready.connect(_check_new_node.bind(n), CONNECT_ONE_SHOT)
	else:
		_check_new_node(n)


func _check_new_node(n: Node) -> void:
	if is_instance_valid(n) and n.is_in_group("game_events"):
		_connect_node(n)


func _on_kill(killer: Variant = null, victim: Variant = null, headshot: Variant = false, _x: Variant = null) -> void:
	# A null killer is the local player (02-architecture.md); a null victim is nobody.
	var killer_local := _is_local(killer)
	var victim_local := victim != null and _is_local(victim)
	if killer_local and not victim_local:
		add("kills")
		if headshot is bool and headshot:
			add("headshots")
	if victim_local:
		add("deaths")


func _on_fired(shooter: Variant = null, _a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if _is_local(shooter):
		add("shots_fired")


func _on_hit(shooter: Variant = null, _target: Variant = null, _headshot: Variant = false, _c: Variant = null) -> void:
	if _is_local(shooter):
		add("shots_hit")


func _on_wall_run(runner: Variant = null, meters: Variant = 0.0, _b: Variant = null, _c: Variant = null) -> void:
	if _is_local(runner) and (meters is float or meters is int) and float(meters) > 0.0:
		add("wallrun_distance", float(meters))


func _on_slide(runner: Variant = null, _a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if _is_local(runner):
		add("slides")


func _on_mantle(runner: Variant = null, _a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if _is_local(runner):
		add("mantles")


func _on_match_started(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	begin_match()


func _on_match_ended(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	end_match()
