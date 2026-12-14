extends Node
## Bot brain. Child of bot_agent (created by it through preload). Reads the world, picks a state and
## drives the agent only through set_intent(move_dir, wants_jump, wants_slide, look_dir). The anim
## flags aiming, firing and reloading are set on the agent directly (agent contract).
## States: SEEK, ENGAGE, COVER, RELOAD, RESPAWN_WAIT. No parkour here (that is the parkour chunk).
## Pathing uses the waypoint graph (group "waypoint_graph"); without it the bot steers in a straight
## line with a forward and down ray check for walls and drops.
## Optional M5 helpers: scripts/systems/bot_aim_model.gd, scripts/systems/cover_scoring.gd,
## scripts/fx/muzzle_flash_fx.gd (all used through has_method checks).

const Tuning = preload("res://scripts/tuning.gd")

const AIM_MODEL_PATH := "res://scripts/systems/bot_aim_model.gd"
const COVER_SCORING_PATH := "res://scripts/systems/cover_scoring.gd"
const MUZZLE_FX_PATH := "res://scripts/fx/muzzle_flash_fx.gd"

enum State { SEEK, ENGAGE, COVER, RELOAD, RESPAWN_WAIT }
const STATE_NAMES := ["SEEK", "ENGAGE", "COVER", "RELOAD", "RESPAWN_WAIT"]

const VISION_INTERVAL := 0.1
const REPATH_INTERVAL := 1.5
const WAYPOINT_REACH := 0.9
const GOAL_REACH := 2.0
const STUCK_TIME := 1.5
const HEAD_ZONE := 0.32
const PROBE_DIST := 1.2

var agent: CharacterBody3D
var difficulty := -1.0
var state: int = State.SEEK

# Derived from difficulty
var reaction_time := 0.4
var aim_error_deg := 2.0
var burst_range := Vector2i(3, 5)
var burst_pause := 0.5
var strafe_period := 1.0
var damage_factor := 0.8
var fire_interval := 0.09

var rng := RandomNumberGenerator.new()

var _aim_model: Object = null
var _cover_scoring: Object = null
var _fx: Object = null

# Perception
var target: Node3D = null
var _react_t := 0.0
var _last_seen_pos := Vector3.ZERO
var _last_seen_age := INF
var _vision_t := 0.0
var _visible_enemies: Array[Node3D] = []

# Navigation
var _path := PackedVector3Array()
var _path_i := 0
var _goal := Vector3.ZERO
var _has_goal := false
var _repath_t := 0.0
var _stuck_t := 0.0

# Combat
var ammo: int = Tuning.GUN_MAG
var _fire_cd := 0.0
var _burst_left := 0
var _burst_wait := 0.0
var _strafe_dir := 1.0
var _strafe_t := 0.0
var _reload_t := 0.0
var _cover_hold_t := 0.0
var _cover_cooldown := 0.0
var _cover_reached := false


func _ready() -> void:
	rng.randomize()
	agent = get_parent() as CharacterBody3D
	_load_helpers()
	if difficulty < 0.0:
		difficulty = _initial_difficulty()
	set_difficulty(difficulty)
	if agent != null and agent.has_signal("damaged"):
		agent.connect("damaged", _on_damaged)


func _load_helpers() -> void:
	_aim_model = _instance_of(AIM_MODEL_PATH)
	_cover_scoring = _instance_of(COVER_SCORING_PATH)
	_fx = _instance_of(MUZZLE_FX_PATH)
	if _fx is Node:
		(_fx as Node).name = "MuzzleFx"
		add_child(_fx as Node)


func _instance_of(path: String) -> Object:
	if not ResourceLoader.exists(path):
		return null
	var s = load(path)
	if s is Script and (s as Script).can_instantiate():
		return s.new()
	return null


func _initial_difficulty() -> float:
	if agent != null:
		if "difficulty" in agent:
			return clampf(float(agent.get("difficulty")), 0.0, 1.0)
		if agent.has_meta("difficulty"):
			return clampf(float(agent.get_meta("difficulty")), 0.0, 1.0)
	return clampf(Tuning.BOT_SKILL_DEFAULT + rng.randf_range(-Tuning.BOT_SKILL_SPREAD, Tuning.BOT_SKILL_SPREAD), 0.0, 1.0)


## Difficulty 0 (easy) to 1 (hard). Sets reaction time, aim error, bursts, strafing and damage.
func set_difficulty(d: float) -> void:
	difficulty = clampf(d, 0.0, 1.0)
	reaction_time = lerpf(Tuning.BOT_REACTION_EASY, Tuning.BOT_REACTION_HARD, difficulty)
	if _aim_model != null and _aim_model.has_method("reaction_time"):
		reaction_time = clampf(float(_aim_model.call("reaction_time", difficulty, rng.randi())), 0.1, 0.8)
	aim_error_deg = lerpf(Tuning.BOT_AIM_ERROR_EASY, Tuning.BOT_AIM_ERROR_HARD, difficulty)
	burst_range = Vector2i(
		int(round(lerpf(Tuning.BOT_BURST_EASY.x, Tuning.BOT_BURST_HARD.x, difficulty))),
		int(round(lerpf(Tuning.BOT_BURST_EASY.y, Tuning.BOT_BURST_HARD.y, difficulty))))
	burst_pause = lerpf(Tuning.BOT_BURST_PAUSE_EASY, Tuning.BOT_BURST_PAUSE_HARD, difficulty)
	strafe_period = lerpf(Tuning.BOT_STRAFE_PERIOD_EASY, Tuning.BOT_STRAFE_PERIOD_HARD, difficulty)
	damage_factor = lerpf(Tuning.BOT_DAMAGE_EASY, Tuning.BOT_DAMAGE_HARD, difficulty)
	fire_interval = 60.0 / maxf(Tuning.GUN_RPM * Tuning.BOT_RPM_FACTOR, 1.0)


func state_name() -> String:
	return STATE_NAMES[state]


# ---------------------------------------------------------------- main loop

func _physics_process(delta: float) -> void:
	if agent == null or not is_instance_valid(agent) or not agent.is_inside_tree():
		return
	if bool(agent.get("dead")):
		_enter_respawn_wait()
		agent.call("set_intent", Vector3.ZERO, false, false, Vector3.ZERO)
		return
	if state == State.RESPAWN_WAIT:
		_reset_after_respawn()
	if target != null and not is_instance_valid(target):
		target = null
		_visible_enemies.clear()

	_tick_timers(delta)
	_vision_t -= delta
	if _vision_t <= 0.0:
		_vision_t = VISION_INTERVAL
		_update_vision()
	if target != null and _visible_enemies.has(target):
		_react_t += delta
		_last_seen_pos = target.global_position
		_last_seen_age = 0.0
	else:
		_last_seen_age += delta

	_choose_state()

	var move := Vector3.ZERO
	var look: Vector3 = agent.get("look_dir")
	match state:
		State.SEEK:
			var r := _do_seek(delta)
			move = r[0]
			look = r[1]
		State.ENGAGE:
			var r := _do_engage(delta)
			move = r[0]
			look = r[1]
		State.COVER, State.RELOAD:
			var r := _do_retreat(delta)
			move = r[0]
			look = r[1]

	_update_stuck(delta, move)
	agent.set("reloading", state == State.RELOAD)
	agent.call("set_intent", move, false, false, look)


func _tick_timers(delta: float) -> void:
	_fire_cd = maxf(_fire_cd - delta, 0.0)
	_burst_wait = maxf(_burst_wait - delta, 0.0)
	_repath_t -= delta
	_cover_cooldown = maxf(_cover_cooldown - delta, 0.0)
	_strafe_t -= delta
	if _strafe_t <= 0.0:
		_strafe_t = strafe_period * rng.randf_range(0.6, 1.4)
		if rng.randf() < 0.75:
			_strafe_dir = -_strafe_dir


func _enter_respawn_wait() -> void:
	if state == State.RESPAWN_WAIT:
		return
	state = State.RESPAWN_WAIT
	agent.set("firing", false)
	agent.set("aiming", false)
	agent.set("reloading", false)
	target = null
	_visible_enemies.clear()
	_last_seen_age = INF
	_clear_path()
	_has_goal = false


func _reset_after_respawn() -> void:
	state = State.SEEK
	ammo = Tuning.GUN_MAG
	_reload_t = 0.0
	_burst_left = 0
	_react_t = 0.0
	_cover_cooldown = 0.0
	_clear_path()
	_has_goal = false


func _choose_state() -> void:
	var ratio := _health_ratio()
	if state == State.RELOAD:
		if _reload_t > 0.0:
			return
		ammo = Tuning.GUN_MAG
		state = State.SEEK
	if ammo <= 0:
		_enter_reload()
		return
	if state == State.COVER:
		if _cover_reached and _cover_hold_t <= 0.0:
			_cover_cooldown = Tuning.BOT_COVER_COOLDOWN
			state = State.SEEK
		else:
			return
	if ratio < Tuning.BOT_COVER_HEALTH and _cover_cooldown <= 0.0 and _last_seen_age < Tuning.BOT_MEMORY_TIME:
		_enter_cover(Tuning.BOT_COVER_HOLD)
		return
	if target != null and _visible_enemies.has(target):
		if state != State.ENGAGE:
			state = State.ENGAGE
			_clear_path()
	elif state != State.SEEK:
		state = State.SEEK
		_clear_path()
		_has_goal = false


func _enter_reload() -> void:
	_enter_cover(0.0)
	state = State.RELOAD
	_reload_t = Tuning.GUN_RELOAD_EMPTY
	_burst_left = 0
	agent.set("firing", false)


func _enter_cover(hold: float) -> void:
	state = State.COVER
	_cover_hold_t = hold
	_cover_reached = false
	_clear_path()
	_goal = _pick_cover_point()
	_has_goal = true


func _health_ratio() -> float:
	var mh := float(agent.get("max_health"))
	return float(agent.get("health")) / mh if mh > 0.0 else 1.0


# ---------------------------------------------------------------- states

func _do_seek(delta: float) -> Array:
	agent.set("aiming", false)
	agent.set("firing", false)
	var pos := agent.global_position
	var remembered := _last_seen_age < Tuning.BOT_MEMORY_TIME
	if remembered:
		if not _has_goal or _goal.distance_to(_last_seen_pos) > 3.0:
			_set_goal(_last_seen_pos)
	elif not _has_goal or _flat_dist(pos, _goal) < GOAL_REACH:
		_set_goal(_pick_seek_point())
	var move := _steer_to_goal(delta)
	var look := move
	if remembered:
		look = _last_seen_pos + Vector3.UP * _eye_height() - _eye_pos()
	if look.length_squared() < 0.0001:
		look = agent.get("look_dir")
	return [move, look]


func _do_engage(delta: float) -> Array:
	agent.set("aiming", true)
	var pos := agent.global_position
	var aim_at := _aim_point(target)
	var to_t := target.global_position - pos
	var flat := Vector3(to_t.x, 0.0, to_t.z)
	var dist := flat.length()
	var fwd := flat / dist if dist > 0.01 else -agent.global_transform.basis.z
	var right := fwd.cross(Vector3.UP).normalized()
	var advance := 0.0
	if dist > Tuning.BOT_ENGAGE_MAX:
		advance = 1.0
	elif dist < Tuning.BOT_ENGAGE_MIN:
		advance = -0.8
	var move := right * _strafe_dir * 0.55 + fwd * advance * 0.6
	if move.length_squared() > 0.0001 and not _dir_clear(move.normalized()):
		_strafe_dir = -_strafe_dir
		move = right * _strafe_dir * 0.55 + fwd * advance * 0.6
		if not _dir_clear(move.normalized()):
			move = fwd * advance * 0.6 if _dir_clear(fwd * signf(advance + 0.001)) else Vector3.ZERO
	_shoot_logic(delta, aim_at, dist)
	return [move, aim_at - _eye_pos()]


func _do_retreat(delta: float) -> Array:
	var move := _steer_to_goal(delta)
	if not _cover_reached and _flat_dist(agent.global_position, _goal) < GOAL_REACH:
		_cover_reached = true
	if _cover_reached:
		move = Vector3.ZERO
		_cover_hold_t -= delta
	if state == State.RELOAD:
		_reload_t -= delta
	var look := move
	var shooting := false
	if target != null and _visible_enemies.has(target):
		var aim_at := _aim_point(target)
		look = aim_at - _eye_pos()
		if state == State.COVER:
			agent.set("aiming", true)
			_shoot_logic(delta, aim_at, agent.global_position.distance_to(target.global_position))
			shooting = true
	elif _last_seen_age < Tuning.BOT_MEMORY_TIME and _cover_reached:
		look = _last_seen_pos + Vector3.UP * _eye_height() - _eye_pos()
	if not shooting:
		agent.set("aiming", false)
		agent.set("firing", false)
	if look.length_squared() < 0.0001:
		look = agent.get("look_dir")
	return [move, look]


# ---------------------------------------------------------------- vision

func _update_vision() -> void:
	_visible_enemies.clear()
	var best: Node3D = null
	var best_d := INF
	for e in _enemies():
		if _can_see(e):
			_visible_enemies.append(e)
			var d := agent.global_position.distance_to(e.global_position)
			if d < best_d:
				best_d = d
				best = e
	if best != target:
		# Keep the current target while it stays visible, otherwise switch (reaction restarts).
		if target == null or not _visible_enemies.has(target):
			target = best
			_react_t = 0.0


func _enemies() -> Array[Node3D]:
	var out: Array[Node3D] = []
	var my_team := _team_of(agent)
	if my_team == "":
		return out
	var seen := {}
	var nodes: Array = get_tree().get_nodes_in_group("bot")
	nodes.append_array(get_tree().get_nodes_in_group("player"))
	for n in nodes:
		if n == agent or not (n is Node3D) or not is_instance_valid(n) or seen.has(n):
			continue
		seen[n] = true
		if "dead" in n and bool(n.get("dead")):
			continue
		var t := _team_of(n)
		if t != "" and t != my_team:
			out.append(n)
	return out


static func _team_of(n: Node) -> String:
	if n == null:
		return ""
	if "team" in n:
		var t := str(n.get("team"))
		if t != "":
			return t
	if n.has_meta("team"):
		return str(n.get_meta("team"))
	if n.is_in_group("team_red"):
		return "red"
	if n.is_in_group("team_blue"):
		return "blue"
	return ""


func _can_see(e: Node3D) -> bool:
	var eye := _eye_pos()
	var head := e.global_position + Vector3.UP * _eye_height()
	var to := head - eye
	var dist := to.length()
	if dist > Tuning.BOT_VIEW_RANGE or dist < 0.01:
		return false
	var fwd: Vector3 = agent.get("look_dir")
	if fwd.length_squared() < 0.0001:
		fwd = -agent.global_transform.basis.z
	if rad_to_deg(fwd.normalized().angle_to(to / dist)) > Tuning.BOT_FOV_DEG * 0.5:
		return false
	var hit := _ray(eye, head)
	return hit.is_empty() or _is_part_of(hit.get("collider"), e)


func _on_damaged(_runner, _amount, _hit_pos, _headshot, attacker) -> void:
	if attacker is Node3D and is_instance_valid(attacker) and attacker != agent:
		_last_seen_pos = (attacker as Node3D).global_position
		_last_seen_age = 0.0


# ---------------------------------------------------------------- shooting

func _shoot_logic(_delta: float, aim_at: Vector3, dist: float) -> void:
	if _react_t < reaction_time or ammo <= 0:
		agent.set("firing", false)
		return
	if _burst_left <= 0:
		if _burst_wait > 0.0:
			agent.set("firing", false)
			return
		_burst_left = _new_burst()
	if _fire_cd > 0.0:
		return
	_fire(aim_at, dist)
	_fire_cd = fire_interval
	_burst_left -= 1
	ammo -= 1
	agent.set("firing", true)
	if _burst_left <= 0:
		_burst_wait = burst_pause * rng.randf_range(0.7, 1.3)


func _new_burst() -> int:
	if _aim_model != null and _aim_model.has_method("burst_length"):
		return maxi(1, int(_aim_model.call("burst_length", difficulty, rng)))
	return rng.randi_range(mini(burst_range.x, burst_range.y), maxi(burst_range.x, burst_range.y))


func _aim_point(e: Node3D) -> Vector3:
	# Harder bots aim a bit higher (towards the head).
	return e.global_position + Vector3.UP * lerpf(1.05, 1.35, difficulty)


func _current_error(dist: float) -> float:
	if _aim_model != null and _aim_model.has_method("aim_error_deg"):
		var tspeed := 0.0
		if target != null and "velocity" in target:
			var v: Vector3 = target.get("velocity")
			tspeed = Vector2(v.x, v.z).length()
		var moving := float(agent.call("horizontal_speed")) > 1.0
		return float(_aim_model.call("aim_error_deg", difficulty, dist, tspeed, moving))
	return aim_error_deg


func _cone(dir: Vector3, err_deg: float) -> Vector3:
	if _aim_model != null and _aim_model.has_method("apply_error"):
		return _aim_model.call("apply_error", dir, err_deg, rng)
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var t := dir.cross(up).normalized()
	var b := dir.cross(t)
	var phi := acos(1.0 - rng.randf() * (1.0 - cos(deg_to_rad(err_deg))))
	var theta := rng.randf_range(0.0, TAU)
	return (dir * cos(phi) + t * sin(phi) * cos(theta) + b * sin(phi) * sin(theta)).normalized()


func _fire(aim_at: Vector3, dist: float) -> void:
	var eye := _eye_pos()
	var base := (aim_at - eye).normalized()
	var dir := _cone(base, _current_error(dist))
	var muzzle := eye + base * 0.5 + Vector3.DOWN * 0.2
	var end := eye + dir * Tuning.GUN_RANGE
	var hit := _ray(eye, end)
	if not hit.is_empty():
		end = hit["position"]
		_apply_hit(hit.get("collider"), end)
	_spawn_fx(muzzle, end, not hit.is_empty())


func _apply_hit(collider: Object, point: Vector3) -> void:
	var n := collider as Node
	var depth := 0
	while n != null and depth < 4:
		if n.has_method("take_damage") or n.has_method("hit"):
			break
		n = n.get_parent()
		depth += 1
	if n == null or n == agent:
		return
	var dmg := Tuning.GUN_DAMAGE * damage_factor
	var headshot := false
	if n is Node3D:
		headshot = point.y - (n as Node3D).global_position.y >= Tuning.STAND_HEIGHT - HEAD_ZONE
	if n.has_method("take_damage"):
		var argc := _method_argc(n, "take_damage")
		if argc >= 4 or argc < 0:
			n.call("take_damage", dmg, point, headshot, agent)
		elif argc == 1:
			n.call("take_damage", dmg)
		else:
			n.call("take_damage", dmg, point)
	elif n.has_method("hit"):
		n.call("hit", dmg * (Tuning.GUN_HEADSHOT_MULT if headshot else 1.0), point)


static func _method_argc(n: Object, method: String) -> int:
	for m in n.get_method_list():
		if m.get("name", "") == method:
			return (m.get("args", []) as Array).size()
	return -1


func _spawn_fx(muzzle: Vector3, end: Vector3, did_hit: bool) -> void:
	if _fx == null:
		return
	if _fx.has_method("spawn_shot"):
		_fx.call("spawn_shot", muzzle, end, did_hit)
		return
	if _fx.has_method("flash"):
		_fx.call("flash", muzzle, (end - muzzle).normalized())
	elif _fx.has_method("spawn"):
		_fx.call("spawn", muzzle, (end - muzzle).normalized())
	if _fx.has_method("tracer"):
		_fx.call("tracer", muzzle, end)
	elif _fx.has_method("spawn_tracer"):
		_fx.call("spawn_tracer", muzzle, end)


# ---------------------------------------------------------------- navigation

func _graph() -> Node:
	var g := get_tree().get_first_node_in_group("waypoint_graph")
	if g != null and g.has_method("is_ready") and bool(g.call("is_ready")) and g.has_method("find_path"):
		return g
	return null


func _set_goal(p: Vector3) -> void:
	_goal = p
	_has_goal = true
	_clear_path()


func _clear_path() -> void:
	_path = PackedVector3Array()
	_path_i = 0
	_repath_t = 0.0


func _pick_seek_point() -> Vector3:
	var pos := agent.global_position
	for grp in ["objective", "bot_objective", "capture_point", "flag"]:
		var o := get_tree().get_first_node_in_group(grp)
		if o is Node3D:
			var off := Vector3(rng.randf_range(-6.0, 6.0), 0.0, rng.randf_range(-6.0, 6.0))
			return (o as Node3D).global_position + off
	var g := _graph()
	if g != null and g.has_method("random_point"):
		return g.call("random_point")
	var a := rng.randf_range(0.0, TAU)
	return pos + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(8.0, 20.0)


func _steer_to_goal(_delta: float) -> Vector3:
	var pos := agent.global_position
	var g := _graph()
	if g != null:
		if _path.is_empty() or _repath_t <= 0.0:
			_path = g.call("find_path", pos, _goal)
			_path_i = 0
			_repath_t = REPATH_INTERVAL
		while _path_i < _path.size() and _flat_dist(pos, _path[_path_i]) < WAYPOINT_REACH:
			_path_i += 1
		if _path_i < _path.size():
			var d := _flat(_path[_path_i] - pos)
			return d.normalized() if d.length_squared() > 0.0001 else Vector3.ZERO
	# Straight line (no graph, or the path ran out next to the goal).
	var to := _flat(_goal - pos)
	if to.length() < 0.5:
		return Vector3.ZERO
	return _avoid(to.normalized())


## Tries the wanted direction, then fans out left and right until one passes the probe.
func _avoid(dir: Vector3) -> Vector3:
	if _dir_clear(dir):
		return dir
	for deg: float in [35.0, -35.0, 70.0, -70.0, 110.0, -110.0]:
		var d := dir.rotated(Vector3.UP, deg_to_rad(deg))
		if _dir_clear(d):
			return d
	return -dir


## Forward ray at knee and chest height, then a down ray from the probe point for a floor.
func _dir_clear(dir: Vector3) -> bool:
	var flat := _flat(dir)
	if flat.length_squared() < 0.0001:
		return true
	flat = flat.normalized()
	var pos := agent.global_position
	for h: float in [0.5, 1.2]:
		var from := pos + Vector3.UP * h
		if not _ray(from, from + flat * PROBE_DIST).is_empty():
			return false
	var probe := pos + flat * PROBE_DIST + Vector3.UP * 0.5
	return not _ray(probe, probe + Vector3.DOWN * 2.5).is_empty()


func _update_stuck(delta: float, move: Vector3) -> void:
	if move.length_squared() > 0.04 and float(agent.call("horizontal_speed")) < 0.5:
		_stuck_t += delta
		if _stuck_t > STUCK_TIME:
			_stuck_t = 0.0
			if state == State.SEEK and _last_seen_age >= Tuning.BOT_MEMORY_TIME:
				_set_goal(_pick_seek_point())
			else:
				_clear_path()
	else:
		_stuck_t = 0.0


func _pick_cover_point() -> Vector3:
	var pos := agent.global_position
	var threats: Array = []
	for e in _visible_enemies:
		if is_instance_valid(e):
			threats.append(e.global_position)
	if threats.is_empty() and _last_seen_age < Tuning.BOT_MEMORY_TIME:
		threats.append(_last_seen_pos)
	var away := Vector3.ZERO
	for t in threats:
		away += _flat(pos - (t as Vector3))
	away = away.normalized() if away.length_squared() > 0.0001 else -_flat(-agent.global_transform.basis.z).normalized()

	var g := _graph()
	if g != null and "points" in g:
		var all: PackedVector3Array = g.get("points")
		var cands := PackedVector3Array()
		var step := maxi(1, all.size() / 400)
		for i in range(0, all.size(), step):
			var p := all[i]
			if p.distance_to(pos) <= Tuning.BOT_COVER_RADIUS:
				cands.append(p)
				if cands.size() >= 60:
					break
		if not cands.is_empty():
			var space := agent.get_world_3d().direct_space_state
			if _cover_scoring != null and _cover_scoring.has_method("best_point"):
				var idx := int(_cover_scoring.call("best_point", cands, pos, threats, space))
				if idx >= 0 and idx < cands.size():
					return cands[idx]
			var best := cands[0]
			var best_s := -INF
			for p in cands:
				var s := _cover_score(p, pos, threats, away)
				if s > best_s:
					best_s = s
					best = p
			return best
	return pos + away * 10.0


func _cover_score(p: Vector3, self_pos: Vector3, threats: Array, away: Vector3) -> float:
	var s := 0.0
	for t in threats:
		var eye := (t as Vector3) + Vector3.UP * _eye_height()
		s += 2.0 if not _ray(eye, p + Vector3.UP * 1.0).is_empty() else -2.0
		var d := p.distance_to(t)
		if d < 6.0:
			s -= 2.0
	s += _flat(p - self_pos).normalized().dot(away)
	s -= p.distance_to(self_pos) / Tuning.BOT_COVER_RADIUS
	return s


# ---------------------------------------------------------------- utils

func _eye_height() -> float:
	return Tuning.STAND_HEIGHT - 0.12


func _eye_pos() -> Vector3:
	var h := _eye_height()
	if bool(agent.get("crouched")):
		h = Tuning.CROUCH_HEIGHT - 0.12
	return agent.global_position + Vector3.UP * h


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var space := agent.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [agent.get_rid()]
	return space.intersect_ray(q)


static func _is_part_of(collider: Object, e: Node) -> bool:
	var n := collider as Node
	while n != null:
		if n == e:
			return true
		n = n.get_parent()
	return false


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func _flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()
