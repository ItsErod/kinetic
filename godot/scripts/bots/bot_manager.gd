extends Node
## Bot match manager. Group "bot_manager". Does nothing until start_match() is called (tablet, debug menu,
## or the --bots=N user arg, which starts a match once the hub is ready).
## Spawns per_team - 1 bots on the player's team and per_team on the other, respawns dead bots after
## Tuning.BOT_RESPAWN_DELAY at the spawn point farthest from living enemies, and keeps a kill/death table
## keyed by callsign (get_scores(), signal scores_changed).
## Spawn points: Duet "spawn_system" node (pick_spawn / spawn_points) if present, else Marker3D nodes in
## groups "spawn_red" / "spawn_blue", else "player_spawn" markers spread west (red, -X) and east (blue, +X).

signal scores_changed(scores: Dictionary)
signal match_started(per_team: int, player_team: String)
signal match_stopped

const Tuning = preload("res://scripts/tuning.gd")
const BOT_AGENT_PATH := "res://scripts/bots/bot_agent.gd"
const CALLSIGNS_PATH := "res://scripts/systems/bot_callsigns.gd"
const TEAMS := ["red", "blue"]

var running := false
var player_team := "blue"
var difficulty := Tuning.BOT_MATCH_DIFFICULTY
var bots: Array[Node3D] = []

var _scores := {}               # callsign -> {"kills": int, "deaths": int}
var _respawn_t := {}            # bot instance id -> seconds left
var _connected_sources: Array = []
var _rng := RandomNumberGenerator.new()
var _used_names := {}


func _init() -> void:
	add_to_group("bot_manager")


func _ready() -> void:
	_rng.randomize()
	var n := _cmdline_bot_count()
	if n > 0:
		_start_when_ready.call_deferred(n)


func _cmdline_bot_count() -> int:
	for a in OS.get_cmdline_user_args():
		var s := str(a)
		if s.begins_with("--bots="):
			return maxi(0, s.trim_prefix("--bots=").to_int())
	return 0


func _start_when_ready(n: int) -> void:
	# Hub parts build in _ready; wait two frames so spawn markers and the player exist.
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree():
		start_match(n)


# ---------------------------------------------------------------- match control

func start_match(per_team: int = Tuning.BOT_MATCH_PER_TEAM, p_player_team: String = "blue", p_difficulty: float = Tuning.BOT_MATCH_DIFFICULTY) -> void:
	if not is_inside_tree():
		return
	stop_match()
	if not ResourceLoader.exists(BOT_AGENT_PATH):
		push_warning("bot_manager: bot_agent.gd missing, no bots spawned")
		return
	player_team = p_player_team if p_player_team in TEAMS else "blue"
	difficulty = clampf(p_difficulty, 0.0, 1.0)
	per_team = maxi(per_team, 0)
	running = true
	_scores.clear()
	_used_names.clear()
	_connect_game_events()
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		_set_team(player, player_team)
		_ensure_score(_name_of(player))
	var other := _other(player_team)
	var counts := {player_team: maxi(per_team - 1, 0), other: per_team}
	for team in TEAMS:
		for i in range(int(counts[team])):
			_spawn_bot(team, i)
	match_started.emit(per_team, player_team)
	scores_changed.emit(get_scores())


func stop_match() -> void:
	var tm := _team_manager()
	for b in bots:
		if is_instance_valid(b):
			if tm != null and tm.has_method("remove"):
				tm.call("remove", b)
			b.queue_free()
	bots.clear()
	_respawn_t.clear()
	if running:
		running = false
		match_stopped.emit()


func is_running() -> bool:
	return running


func get_scores() -> Dictionary:
	return _scores.duplicate(true)


func bot_count(team: String = "") -> int:
	var n := 0
	for b in bots:
		if is_instance_valid(b) and (team == "" or str(b.get("team")) == team):
			n += 1
	return n


# ---------------------------------------------------------------- spawning

func _spawn_bot(team: String, index: int) -> void:
	var script = load(BOT_AGENT_PATH)
	if script == null:
		return
	var bot = script.new()
	if not (bot is Node3D):
		if bot is Node:
			bot.free()
		return
	var callsign := _pick_name(team, index)
	bot.name = "Bot_%s_%s" % [team, callsign.validate_node_name()]
	bot.set_meta("callsign", callsign)
	bot.set_meta("display_name", callsign)
	bot.set_meta("difficulty", difficulty)
	bot.set_meta("team", team)
	if "team" in bot:
		bot.set("team", team)
	var parent: Node = get_parent() if get_parent() != null else self
	parent.add_child(bot)
	_set_team(bot, team)
	bot.global_position = _spawn_position(team, bot, index)
	bots.append(bot)
	_ensure_score(callsign)
	if bot.has_signal("died"):
		bot.connect("died", _on_bot_died)
	if bot.has_signal("respawned"):
		bot.connect("respawned", _on_bot_respawned)


func _pick_name(team: String, index: int) -> String:
	var name := ""
	if ResourceLoader.exists(CALLSIGNS_PATH):
		var cs = load(CALLSIGNS_PATH)
		if cs != null:
			var seed := _rng.randi() % 1000
			for attempt in range(64):
				var n := str(cs.call("pick", team, seed + attempt))
				if not _used_names.has(n):
					name = n
					break
	if name == "":
		var k := _used_names.size() + 1
		name = "Bot %d" % k
		while _used_names.has(name):
			k += 1
			name = "Bot %d" % k
	_used_names[name] = true
	return name


func _spawn_position(team: String, body: Node3D, index: int) -> Vector3:
	var ss := get_tree().get_first_node_in_group("spawn_system")
	if ss != null:
		if ss.has_method("pick_spawn"):
			var p = ss.call("pick_spawn", team, body)
			if p is Node3D:
				return _jitter(p.global_position)
		if ss.has_method("spawn_points"):
			var pts = ss.call("spawn_points", team)
			if pts is Array and not pts.is_empty():
				return _jitter(_farthest_from_enemies(pts, team, body).global_position)
	var markers: Array = []
	for n in get_tree().get_nodes_in_group("spawn_" + team):
		if n is Node3D:
			markers.append(n)
	if not markers.is_empty():
		return _jitter(_farthest_from_enemies(markers, team, body).global_position)
	# Fallback: spread around the player spawn, red west (-X), blue east (+X).
	var origin := Vector3(0, 0.1, 0)
	var ps := get_tree().get_first_node_in_group("player_spawn")
	if ps is Node3D:
		origin = ps.global_position
	var side := -1.0 if team == "red" else 1.0
	var row := index % 3
	var col := index / 3
	var offset := Vector3(side * (Tuning.BOT_SPAWN_SIDE_X + col * Tuning.BOT_SPAWN_SPREAD), 0.0,
		(row - 1) * Tuning.BOT_SPAWN_SPREAD)
	return origin + offset + Vector3(_rng.randf_range(-0.5, 0.5), 0.0, _rng.randf_range(-0.5, 0.5))


func _farthest_from_enemies(points: Array, team: String, exclude: Node) -> Node3D:
	var enemies := _living_enemies(team, exclude)
	var best: Node3D = null
	var best_d := -1.0
	for p in points:
		if not (p is Node3D):
			continue
		var nearest := 1e9
		for e in enemies:
			nearest = minf(nearest, e.global_position.distance_to(p.global_position))
		nearest += _rng.randf() * 0.01  # tie break
		if nearest > best_d:
			best_d = nearest
			best = p
	return best


func _living_enemies(team: String, exclude: Node) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var seen := {}
	for g in ["bot", "player"]:
		for n in get_tree().get_nodes_in_group(g):
			if n == exclude or seen.has(n) or not (n is Node3D) or not n.is_inside_tree():
				continue
			seen[n] = true
			var is_dead := bool(n.get_meta("dead", false))
			if "dead" in n:
				is_dead = bool(n.get("dead"))
			if is_dead:
				continue
			if _team_of(n) != team:
				out.append(n)
	return out


func _jitter(p: Vector3) -> Vector3:
	var j := Tuning.BOT_SPAWN_JITTER
	return p + Vector3(_rng.randf_range(-j, j), 0.0, _rng.randf_range(-j, j))


func _process(delta: float) -> void:
	if _respawn_t.is_empty():
		return
	for b in bots.duplicate():
		if not is_instance_valid(b):
			bots.erase(b)
			continue
		var id: int = b.get_instance_id()
		if not _respawn_t.has(id):
			continue
		_respawn_t[id] = float(_respawn_t[id]) - delta
		if float(_respawn_t[id]) <= 0.0:
			_respawn_t.erase(id)
			_respawn_bot(b)
	for id in _respawn_t.keys():
		if not is_instance_valid(instance_from_id(id)):
			_respawn_t.erase(id)


func _respawn_bot(b: Node3D) -> void:
	if not running or not is_instance_valid(b):
		return
	var team := _team_of(b)
	var ss := get_tree().get_first_node_in_group("spawn_system")
	var pos := _spawn_position(team, b, bots.find(b))
	if b.has_method("respawn"):
		b.call("respawn", pos)
	else:
		b.global_position = pos
	b.set_meta("dead", false)
	if ss != null and ss.has_method("start_protection") and "protection_time" in ss:
		ss.call("start_protection", b, float(ss.get("protection_time")))


func _on_bot_died(bot: Node, killer: Node) -> void:
	if not is_instance_valid(bot):
		return
	bot.set_meta("dead", true)
	_record_kill(killer, bot)
	if running:
		_respawn_t[bot.get_instance_id()] = Tuning.BOT_RESPAWN_DELAY


func _on_bot_respawned(bot: Node) -> void:
	if is_instance_valid(bot):
		bot.set_meta("dead", false)


# ---------------------------------------------------------------- scores

func _connect_game_events() -> void:
	for n in get_tree().get_nodes_in_group("game_events"):
		if n.is_in_group("bot") or _connected_sources.has(n):
			continue
		if n.has_signal("kill"):
			n.connect("kill", _on_kill_event)
			_connected_sources.append(n)


## Bot deaths are counted from the bot's own died signal; game_events kills count other victims
## (the player) so nothing is counted twice.
func _on_kill_event(killer: Variant = null, victim: Variant = null, _headshot: Variant = null) -> void:
	if not running or not (victim is Node) or not is_instance_valid(victim):
		return
	if victim.is_in_group("bot") and bots.has(victim):
		return
	_record_kill(killer if killer is Node and is_instance_valid(killer) else null, victim)


func _record_kill(killer: Node, victim: Node) -> void:
	if not running:
		return
	var vname := _name_of(victim)
	_ensure_score(vname)
	_scores[vname]["deaths"] += 1
	if killer != null and is_instance_valid(killer) and killer != victim:
		var kname := _name_of(killer)
		_ensure_score(kname)
		_scores[kname]["kills"] += 1
	scores_changed.emit(get_scores())


func _ensure_score(callsign: String) -> void:
	if not _scores.has(callsign):
		_scores[callsign] = {"kills": 0, "deaths": 0}


func _name_of(n: Node) -> String:
	if n == null or not is_instance_valid(n):
		return "World"
	if n.has_meta("callsign"):
		return str(n.get_meta("callsign"))
	if n.is_in_group("player"):
		return str(n.get_meta("display_name", "Player"))
	return str(n.name)


# ---------------------------------------------------------------- teams

func _team_manager() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("team_manager")


func _set_team(n: Node, team: String) -> void:
	var tm := _team_manager()
	if tm != null:
		if tm.has_method("assign"):
			tm.call("assign", n, team)
		elif tm.has_method("add_member"):
			tm.call("add_member", n, team)
		elif tm.has_method("set_team"):
			tm.call("set_team", n, team)
	if n.has_method("set_team"):
		n.call("set_team", team)
	elif "team" in n:
		n.set("team", team)
	n.set_meta("team", team)


func _team_of(n: Node) -> String:
	if "team" in n and str(n.get("team")) != "":
		return str(n.get("team"))
	return str(n.get_meta("team", ""))


func _other(team: String) -> String:
	return "red" if team == "blue" else "blue"


func _exit_tree() -> void:
	running = false
