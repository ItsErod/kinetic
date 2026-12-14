extends Node
## Only instantiated by bootstrap after an explicit user argument.
const ACTIONS := ["move_forward", "move_back", "move_left", "move_right", "walk", "jump", "crouch", "interact", "fire", "aim", "reload"]
const SAMPLE_SECONDS := 0.25
const GRID := 4.0
var mode := ""
var out_dir := "user://playtest"
var seconds := 140.0
var wall_seconds := 175.0
var started := 0
var elapsed := 0.0
var sample_at := 0.0
var flush_at := 0.0
var player: CharacterBody3D
var gun: Node
var camera: Camera3D
var ready_to_drive := false
var finished := false
var data := {"schema": 1, "pass": "", "complete": false, "trace": [], "states": [], "events": [], "checks": [], "findings": [], "coverage": {}, "grid_size": GRID}
var held := {}
var seen := {}
var finding_keys := {}
var last_state := ""
var state_since := 0.0
var last_position := Vector3.ZERO
var last_sample_time := 0.0
var fixture_until := 0.0
var stuck_origin := Vector3.ZERO
var stuck_since := 0.0
var bad_overlap := 0
var routes: Array = []
var route_index := -1
var route_started := 0.0
var route_seen := {}
var route_eligible := false
var route_evidence := {}
var route: Dictionary = {}
var rng := RandomNumberGenerator.new()
var nav_map := RID()
var graph := AStar3D.new()
var scan_index := 0
var grid_ids := {}
var candidates: Array = []
var path := PackedVector3Array()
var goal_since := 0.0
var combat_stage := 0
var target: Node3D
var previous_health := {}
var shot_targets := {}
var dead_targets := {}
var shots := 0
var hits := 0
var ammo_down := false
var reload_start_ammo := -1
var reload_started_count := 0
var reload_finished_count := 0
var reload_refilled := false
var damage_observed := false
var target_died := false
var target_respawned := false
var player_died := false
var player_respawned := false
var previous_ammo := -1
var next_reload := 0.0

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--playtest="): mode = arg.get_slice("=", 1)
		elif arg.begins_with("--playtest-out="): out_dir = arg.trim_prefix("--playtest-out=")
		elif arg.begins_with("--playtest-seconds="): seconds = clampf(arg.get_slice("=", 1).to_float(), 5.0, 600.0)
		elif arg.begins_with("--playtest-wall-seconds="): wall_seconds = clampf(arg.get_slice("=", 1).to_float(), 5.0, 900.0)
	data["pass"] = mode
	data["requested_seconds"] = seconds
	started = Time.get_ticks_msec()
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100
	process_physics_priority = -100
	rng.seed = 1701
	if out_dir.begins_with("user://") or out_dir.begins_with("res://"):
		out_dir = ProjectSettings.globalize_path(out_dir)
	if DirAccess.make_dir_recursive_absolute(out_dir) != OK:
		push_error("PLAYTEST: cannot create telemetry directory")
		get_tree().quit(2)
		return
	if mode not in ["parkour", "explore", "combat"]:
		_finding("critical", "configuration", "Unknown playtest pass", {"value": mode})
		_finish("invalid pass")
		return
	_write()

func _process(_delta: float) -> void:
	if not finished and ready_to_drive and mode == "combat" and is_instance_valid(player) and is_instance_valid(gun):
		_combat()
	if not finished and (Time.get_ticks_msec() - started) / 1000.0 >= wall_seconds:
		_finding("warning", "wall_budget", "Wall time budget reached; inspect incomplete checks and simulated duration", {})
		_finish("wall time budget")

func _physics_process(delta: float) -> void:
	if finished: return
	elapsed += delta
	if not ready_to_drive:
		if elapsed >= 2.0: _setup()
		return
	if not is_instance_valid(player):
		_finding("critical", "player_lost", "Player disappeared during pass", {})
		_finish("player lost")
		return
	_observe_state()
	if mode == "parkour": _parkour()
	elif mode == "explore": _explore()
	if elapsed >= sample_at:
		sample_at = elapsed + SAMPLE_SECONDS
		_sample()
	if elapsed >= flush_at:
		flush_at = elapsed + 5.0
		_write()
	if elapsed >= seconds: _finish("simulation time budget")

func _setup() -> void:
	# Helper systems (stamina, health) also join "player"; pick the actual body.
	player = null
	for node in get_tree().get_nodes_in_group("player"):
		if node is CharacterBody3D and node.has_method("get_anim_state"):
			player = node
			break
	gun = get_tree().get_first_node_in_group("gun")
	camera = get_tree().get_first_node_in_group("player_camera") as Camera3D
	if player == null or camera == null or not player.has_method("get_anim_state") or not player.has_method("respawn"):
		_finding("critical", "contract", "Player or camera contract unavailable; upstream may have changed", {})
		_finish("setup failed")
		return
	get_tree().paused = false
	ready_to_drive = true
	last_position = player.global_position
	stuck_origin = last_position
	stuck_since = elapsed
	player.jumped.connect(func(_p): _event("jumped"))
	player.died.connect(func(_p, _killer): player_died = true; _event("player_died"))
	player.respawned.connect(func(_p): player_respawned = true; fixture_until = elapsed + 1.0; _event("player_respawned"))
	for sig in ["slide_started", "mantle_started", "vault_started"]:
		if player.has_signal(sig): player.connect(sig, func(_p): _event(sig))
	var zip = player.get("zipline_ride")
	if is_instance_valid(zip) and zip.has_signal("zip_ended"):
		zip.zip_ended.connect(func(launch):
			_event("zip_ended", {"velocity": _vec(launch)})
			if held.get("jump", false): route_seen["zip_jump"] = true
			if held.get("crouch", false): route_seen["zip_drop"] = true)
	if mode == "parkour":
		routes = preload("res://scripts/playtest/routes.gd").build(get_tree())
		_check("route_geometry", not routes.is_empty(), {"routes": routes.size()})
		_next_route()
	elif mode == "explore":
		nav_map = player.get_world_3d().navigation_map
		_event("exploration_setup", {"navigation_regions": NavigationServer3D.map_get_regions(nav_map).size(), "grid_bounds": [-60, 60, -60, 60]})
	elif mode == "combat":
		if gun == null or not gun.has_signal("weapon_fired") or not gun.has_signal("shot_hit") or not "ammo" in gun:
			_finding("critical", "gun_contract", "Gun contract unavailable", {})
			_finish("setup failed")
			return
		gun.weapon_fired.connect(func(_p): shots += 1; _event("weapon_fired", {"ammo": gun.ammo}))
		gun.shot_hit.connect(_on_shot_hit)
		gun.reload_started.connect(func(_p): reload_started_count += 1; reload_start_ammo = int(gun.ammo); _event("reload_started", {"ammo": gun.ammo}))
		gun.reload_finished.connect(func(_p): reload_finished_count += 1; reload_refilled = reload_refilled or (int(gun.ammo) > reload_start_ammo and int(gun.ammo) == int(gun.mag_size)); _event("reload_finished", {"before": reload_start_ammo, "after": gun.ammo}))
		var targets := get_tree().get_nodes_in_group("target")
		if not targets.is_empty():
			target = targets[0] as Node3D
			_place(Vector3(target.global_position.x, 0.1, target.global_position.z - 6.0), "range firing fixture")
		else: _finding("warning", "targets_missing", "No range targets available; bot phase will still run", {})
	_event("setup_complete")

func _set_action(action: String, down: bool) -> void:
	if not InputMap.has_action(action): return
	if bool(held.get(action, false)) == down: return
	held[action] = down
	if down: Input.action_press(action)
	else: Input.action_release(action)

func _release() -> void:
	for action in ACTIONS: _set_action(action, false)

func _drive(goal: Vector3) -> void:
	var flat := goal - player.global_position
	flat.y = 0.0
	if flat.length() > 0.6:
		player.rotation.y = atan2(-flat.x, -flat.z)
		_set_action("move_forward", true)
	else: _set_action("move_forward", false)

func _place(pos: Vector3, reason: String) -> void:
	_release()
	player.velocity = Vector3.ZERO
	player.global_position = pos
	fixture_until = elapsed + 1.0
	last_position = pos
	stuck_origin = pos
	stuck_since = elapsed
	_event("fixture_placement", {"position": _vec(pos), "reason": reason})

func _observe_state() -> void:
	var state: Dictionary = player.get_anim_state()
	var names: Array[String] = []
	for key in ["sprinting", "crouched", "sliding", "mantling", "vaulting", "dead"]:
		if bool(state.get(key, false)): names.append(key)
	if int(state.get("wallrun_side", 0)) != 0: names.append("wallrun")
	if not bool(state.get("on_floor", false)): names.append("airborne")
	if held.get("walk", false) and float(state.get("speed", 0)) > 0.5: names.append("walking")
	var zip = player.get("zipline_ride")
	if is_instance_valid(zip) and bool(zip.get("active")): names.append("zipline")
	for name_ in names:
		seen[name_] = true
		route_seen[name_] = true
	var key := ",".join(names)
	if key != last_state:
		data.states.append({"t": elapsed, "state": names, "position": _vec(player.global_position)})
		last_state = key
		state_since = elapsed
	elif elapsed - state_since > 8.0 and ("vaulting" in names or "mantling" in names or "sliding" in names or "wallrun" in names):
		_finding("error", "state_stall_" + key, "Movement state persisted longer than 8 seconds", {"state": key})

func _next_route() -> void:
	if not route.is_empty():
		var passed := bool(route_seen.get(route.expect, false))
		_check("move_" + str(route.name), passed, {"expected": route.expect, "observed": route_seen.keys(), "conditions_observed": route_eligible, "conditions": route_evidence}, "error" if route_eligible else "warning")
		_check("waypoint_" + str(route.name), player.global_position.distance_to(route.goal) < 3.0, {"goal": _vec(route.goal), "actual": _vec(player.global_position)}, "warning")
	route_index += 1
	if route_index >= routes.size():
		_finish("routes completed")
		return
	route = routes[route_index]
	route_seen = {}
	route_eligible = false
	route_evidence = {}
	route_started = elapsed
	# Explicit fixture reset prevents a live zipline/mantle from snapping to the old route.
	_reset_abilities()
	if player.has_method("respawn"): player.respawn()
	_place(route.start, "route " + str(route.name))
	_event("route_started", {"name": route.name, "expected": route.expect})

func _reset_abilities() -> void:
	_release()
	for ability in player.get("abilities"):
		if not is_instance_valid(ability): continue
		if ("running" in ability and ability.get("running")) or ("sliding" in ability and ability.get("sliding")):
			if ability.has_method("_end"): ability.call("_end", player)
		for flag in ["active", "vaulting"]:
			if flag in ability: ability.set(flag, false)
		if ability.has_method("_set_cam_tilt"): ability.call("_set_cam_tilt", 0.0)
	var zip = player.get("zipline_ride")
	if is_instance_valid(zip) and bool(zip.get("active")) and zip.has_method("_end"):
		zip.call("_end", player, Vector3.ZERO, false)
	_event("fixture_ability_reset")

func _parkour() -> void:
	if route.is_empty(): return
	var age := elapsed - route_started
	var duration := maxf(3.0, (seconds - 3.0) / maxf(routes.size(), 1))
	if age > duration:
		_next_route()
		return
	if age < 0.35:
		_release()
		return
	var action: String = route.input
	_drive(route.goal)
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var forward := -player.global_basis.z
	var face := _ray(player.global_position + Vector3.UP * 0.5, player.global_position + Vector3.UP * 0.5 + forward * 1.3)
	var jump := false
	var crouch := false
	if action == "walk": _set_action("walk", true)
	if action == "crouch": crouch = true
	if action in ["jump", "gap"]: jump = age > 0.65 and age < 1.1
	if action in ["wallrun", "wall_kick"]:
		jump = age > 0.6
		if action == "wall_kick" and route_seen.has("wallrun"):
			jump = fmod(age, 0.6) > 0.15
	if action in ["vault", "mantle"]: jump = not face.is_empty()
	if action in ["slide", "slide_hop"]:
		crouch = speed >= 6.2 or route_seen.has("sliding")
		if action == "slide_hop":
			jump = route_seen.has("sliding") and age > 1.0
	if action.begins_with("zip"):
		_set_action("interact", age < 0.7)
		_set_action("move_forward", false)
		jump = action == "zip_jump" and age > 1.2
		crouch = action == "zip_drop" and age > 1.2
	_set_action("jump", jump)
	_set_action("crouch", crouch)
	if not route_eligible:
		var eligible := player.is_on_floor() and speed > 1.0
		if action in ["vault", "mantle"]:
			var top := _ray(player.global_position + forward * 0.9 + Vector3.UP * 2.5, player.global_position + forward * 0.9 + Vector3.UP * 0.2)
			eligible = not face.is_empty() and not top.is_empty() and jump and speed > 3.0
			if eligible: route_evidence["obstacle_height"] = (top.position as Vector3).y - player.global_position.y
		elif action in ["wallrun", "wall_kick"]:
			var side := _ray(player.global_position + Vector3.UP, player.global_position + Vector3.UP + player.global_basis.x * 1.3)
			if side.is_empty(): side = _ray(player.global_position + Vector3.UP, player.global_position + Vector3.UP - player.global_basis.x * 1.3)
			eligible = not player.is_on_floor() and jump and speed > 5.0 and not side.is_empty() and side.collider.is_in_group("wallrun")
		elif action.begins_with("zip"): eligible = route_seen.has("zipline")
		elif action in ["slide", "slide_hop"]: eligible = player.is_on_floor() and speed >= 6.2 and crouch
		if eligible:
			route_eligible = true
			route_evidence.merge({"speed": speed, "floor": player.is_on_floor(), "position": _vec(player.global_position), "t": elapsed})

func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [player.get_rid()]
	return player.get_world_3d().direct_space_state.intersect_ray(query)

func _cell(pos: Vector3) -> String:
	return "%d,%d" % [floori(pos.x / GRID), floori(pos.z / GRID)]

func _explore() -> void:
	# Incrementally scan floor and torso clearance. The graph is built only once.
	if scan_index < 900:
		for unused in range(6):
			if scan_index >= 900: break
			var x := scan_index % 30
			var z := scan_index / 30
			var pos := Vector3(-58 + x * GRID, 0, -58 + z * GRID)
			var floor_hit := _ray(pos + Vector3.UP * 1.5, pos - Vector3.UP * 3.0)
			if not floor_hit.is_empty() and (floor_hit.normal as Vector3).y > 0.7:
				pos = floor_hit.position + Vector3.UP * 0.08
				if _ray(pos + Vector3.UP * 0.15, pos + Vector3.UP * 1.8).is_empty() and not _overlap(pos + Vector3.UP * 0.9, 0.35):
					graph.add_point(scan_index, pos)
					grid_ids[Vector2i(x, z)] = scan_index
					candidates.append(_vec(pos))
					for offset in [Vector2i(-1, 0), Vector2i(0, -1)]:
						var neighbor: int = grid_ids.get(Vector2i(x, z) + offset, -1)
						if neighbor >= 0:
							var other := graph.get_point_position(neighbor)
							if absf(other.y - pos.y) < 0.6 and _ray(pos + Vector3.UP, other + Vector3.UP).is_empty() and _ray(pos + Vector3.UP * 0.3, other + Vector3.UP * 0.3).is_empty(): graph.connect_points(scan_index, neighbor)
			scan_index += 1
		if scan_index == 900:
			data["coverage_candidates"] = candidates
			_event("floor_scan_complete", {"candidate_cells": graph.get_point_count()})
		return
	if path.is_empty() or elapsed - goal_since > 12.0:
		if not path.is_empty(): _finding("warning", "unreached_" + _cell(path[-1]), "Waypoint was not reached within 12 seconds; possible obstruction or navigation limitation", {"goal": _vec(path[-1])})
		path = PackedVector3Array()
		var best_score := -INF
		var use_nav := not NavigationServer3D.map_get_regions(nav_map).is_empty()
		for attempt in range(20):
			var proposed := PackedVector3Array()
			if use_nav:
				var goal := NavigationServer3D.map_get_random_point(nav_map, 1, false)
				proposed = NavigationServer3D.map_get_path(nav_map, player.global_position, goal, true)
			elif graph.get_point_count() > 0:
				var ids := graph.get_point_ids()
				var chosen: int = ids[rng.randi_range(0, ids.size() - 1)]
				proposed = graph.get_point_path(graph.get_closest_point(player.global_position), chosen)
				if proposed.is_empty():
					_finding("info", "disconnected_" + str(chosen), "Sampled floor cell is disconnected in the conservative walking graph; parkour access is not evaluated", {"goal": _vec(graph.get_point_position(chosen))})
			if proposed.size() < 2: continue
			var visits: int = data.coverage.get(_cell(proposed[-1]), 0)
			var score := 100.0 / (visits + 1) + minf(player.global_position.distance_to(proposed[-1]), 40) * 0.1
			if score > best_score:
				best_score = score
				path = proposed
		goal_since = elapsed
	if path.is_empty():
		_finding("warning", "no_route", "No reachable exploration waypoint found", {})
		_release()
		return
	while path.size() > 1 and player.global_position.distance_to(path[0]) < 1.5: path.remove_at(0)
	_drive(path[0])
	if player.global_position.distance_to(path[0]) < 1.0: path.remove_at(0)
	_set_action("jump", elapsed - stuck_since > 2.0 and fmod(elapsed, 1.0) < 0.2)

func _combat() -> void:
	var ammo := int(gun.get("ammo"))
	if previous_ammo >= 0 and ammo < previous_ammo: ammo_down = true
	previous_ammo = ammo
	for group in ["target", "bot"]:
		for victim in get_tree().get_nodes_in_group(group):
			if not "health" in victim: continue
			var key := str(victim.get_instance_id())
			var health := float(victim.get("health"))
			if previous_health.has(key) and health < float(previous_health[key]):
				_event("target_health_decreased", {"target": str(victim.get_path()), "before": previous_health[key], "after": health})
			if health <= 0.0 and shot_targets.has(key): dead_targets[key] = true; target_died = true
			if health > 0.0 and dead_targets.has(key):
				target_respawned = true
				_event("target_respawn_observed", {"target": str(victim.get_path()), "health": health})
				dead_targets.erase(key)
			previous_health[key] = health
	if elapsed > seconds * 0.35 and combat_stage == 0:
		combat_stage = 1
		var manager := get_tree().get_first_node_in_group("bot_manager")
		if manager != null and manager.has_method("start_match"):
			manager.start_match(1, "blue", 0.25)
			_check("bots_spawned", not get_tree().get_nodes_in_group("bot").is_empty(), {})
			_event("bot_match_started")
		else: _check("bots_spawned", false, {"reason": "bot manager missing"})
	if combat_stage == 1:
		var nearest := INF
		for bot in get_tree().get_nodes_in_group("bot"):
			if not bot is Node3D or bool(bot.get_meta("dead", false)): continue
			var distance := player.global_position.distance_to(bot.global_position)
			if distance < nearest: nearest = distance; target = bot
	if elapsed > seconds * 0.7 and combat_stage == 1:
		combat_stage = 2
		_release()
		_event("controlled_player_damage", {"amount": 10000, "purpose": "death and automatic respawn contract"})
		if player.has_method("take_damage"): player.take_damage(10000.0)
	if bool(player.get("dead")):
		_release()
		return
	if is_instance_valid(target):
		var aim := target.global_position
		if target.is_in_group("bot"): aim += Vector3.UP * 1.1
		var direction := aim - camera.global_position
		player.rotation.y = atan2(-direction.x, -direction.z)
		var head = player.get("head")
		if head is Node3D: head.rotation.x = atan2(direction.y, Vector2(direction.x, direction.z).length())
		_set_action("move_forward", combat_stage == 1 and direction.length() > 12.0)
	_set_action("aim", true)
	var reload_now := ammo <= 0 or (ammo < int(gun.get("mag_size")) / 2 and fmod(elapsed, 10.0) < 1.0)
	_set_action("fire", not reload_now and not bool(gun.get("reloading")))
	_set_action("reload", reload_now and elapsed >= next_reload)
	if bool(held.get("reload", false)): next_reload = elapsed + 1.0

func _on_shot_hit(_shooter, victim, headshot) -> void:
	hits += 1
	var key := str(victim.get_instance_id())
	shot_targets[key] = true
	var health_after = victim.get("health")
	var health_before = previous_health.get(key)
	if health_before != null and health_after != null and float(health_after) < float(health_before): damage_observed = true
	_event("shot_hit", {"target": str(victim.get_path()), "headshot": headshot, "health_before": health_before, "health_after": health_after})

func _overlap(pos: Vector3, radius: float) -> bool:
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform.origin = pos
	query.exclude = [player.get_rid()]
	return not player.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _sample() -> void:
	var pos := player.global_position
	var velocity := player.velocity
	if not pos.is_finite() or not velocity.is_finite():
		_finding("critical", "nonfinite", "Position or velocity contains NaN or infinity", {})
		_finish("nonfinite physics")
		return
	var entry := {"t": elapsed, "wall_t": (Time.get_ticks_msec() - started) / 1000.0, "position": _vec(pos), "velocity": _vec(velocity), "state": last_state, "fixture": elapsed < fixture_until}
	if mode == "combat": entry.merge({"ammo": gun.get("ammo"), "health": player.get("health"), "armor": player.get("armor")})
	data.trace.append(entry)
	var cell := _cell(pos)
	data.coverage[cell] = int(data.coverage.get(cell, 0)) + 1
	if pos.y < -10 or absf(pos.x) > 180 or absf(pos.z) > 180:
		_finding("critical", "out_of_bounds", "Player fell below kill height or outside conservative level bounds", {"position": _vec(pos)})
		player.respawn()
	if velocity.length() > 100: _finding("error", "extreme_velocity", "Velocity exceeded 100 m/s", {"velocity": _vec(velocity)})
	if elapsed > fixture_until and elapsed - last_sample_time < 0.6 and pos.distance_to(last_position) > 15:
		_finding("error", "teleport", "Unexplained displacement exceeded 15 m per sample", {"from": _vec(last_position), "to": _vec(pos)})
	if not held.get("move_forward", false) or pos.distance_to(stuck_origin) > 0.6 or bool(player.get("dead")):
		stuck_origin = pos
		stuck_since = elapsed
	elif elapsed - stuck_since > 4.0:
		_finding("warning", "stuck_" + cell, "Less than 0.6 m displacement for 4 seconds while requesting movement; possible dead end or softlock", {"position": _vec(pos), "route": route.get("name", "exploration")})
		stuck_since = elapsed
	if elapsed > fixture_until:
		var body_inside := _overlap(pos + Vector3.UP * 0.8, 0.16)
		var camera_inside := _overlap(camera.global_position, 0.06)
		bad_overlap = bad_overlap + 1 if body_inside or camera_inside else 0
		if bad_overlap >= 3:
			_finding("error", "overlap_" + cell, "Body or camera overlaps collision geometry for three samples", {"body": body_inside, "camera": camera_inside, "position": _vec(pos)})
		if pos.y < -1.5 and velocity.y < -2.0 and _ray(pos, pos + Vector3.DOWN * 20).is_empty():
			_finding("critical", "missing_floor_" + cell, "Player below hub floor with no collision beneath", {"position": _vec(pos)})
	last_position = pos
	last_sample_time = elapsed

func _event(name_: String, evidence: Dictionary = {}) -> void:
	data.events.append({"t": elapsed, "name": name_, "evidence": evidence})
	seen[name_] = true
	route_seen[name_] = true
	if name_ == "jumped":
		if last_state.contains("wallrun"): route_seen["wall_kick"] = true
		if last_state.contains("sliding"): route_seen["slide_hop"] = true

func _check(name_: String, passed: bool, evidence: Dictionary, severity: String = "error") -> void:
	data.checks.append({"name": name_, "status": "pass" if passed else "fail", "t": elapsed, "evidence": evidence})
	if not passed: _finding(severity, "check_" + name_, "Check failed: " + name_, evidence)

func _finding(severity: String, key: String, message: String, evidence: Dictionary) -> void:
	if finding_keys.has(key): return
	finding_keys[key] = true
	data.findings.append({"severity": severity, "code": key, "message": message, "t": elapsed, "evidence": evidence})

func _vec(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func _write() -> void:
	data["duration"] = elapsed
	data["wall_duration"] = (Time.get_ticks_msec() - started) / 1000.0
	var temp := out_dir.path_join("telemetry.json.tmp")
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("PLAYTEST: telemetry write failed")
		get_tree().quit(2)
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if DirAccess.rename_absolute(temp, out_dir.path_join("telemetry.json")) != OK:
		push_error("PLAYTEST: telemetry rename failed")
		get_tree().quit(2)

func _finish(reason: String) -> void:
	if finished: return
	finished = true
	_release()
	if mode == "combat" and ready_to_drive and is_instance_valid(gun):
		_check("shooting_fires", shots > 0, {"weapon_fired_signals": shots})
		_check("hits_register", hits > 0, {"shot_hit_signals": hits})
		_check("damage_applies", damage_observed, {"health_samples": previous_health})
		_check("ammo_decreases", ammo_down, {"shots": shots})
		_check("reload_starts", reload_started_count > 0, {"signals": reload_started_count})
		_check("reload_refills", reload_refilled, {"finished_signals": reload_finished_count})
		_check("target_death", target_died, {"dead_targets": dead_targets.keys()})
		_check("target_respawn", target_respawned, {"previously_dead_targets": dead_targets.keys()})
		_check("player_death", player_died, {"controlled_damage_phase": combat_stage == 2})
		_check("player_respawn", player_respawned, {"alive": not bool(player.get("dead"))})
	if mode == "parkour" and route_index < routes.size():
		for index in range(maxi(route_index, 0), routes.size()):
			_check("move_" + str(routes[index].name), index == route_index and route_seen.has(routes[index].expect), {"reason": "time budget ended", "observed": route_seen.keys() if index == route_index else []}, "warning")
	if mode == "explore":
		_check("exploration_moves", data.coverage.size() >= 8, {"visited_cells": data.coverage.size(), "candidate_cells": candidates.size()}, "warning")
		data["coverage_fraction"] = float(data.coverage.size()) / maxf(candidates.size(), 1)
	data["complete"] = ready_to_drive and reason in ["routes completed", "simulation time budget"]
	data["finish_reason"] = reason
	_write()
	print("PLAYTEST DONE ", mode, " ", reason)
	get_tree().quit(0 if data.complete else 2)
