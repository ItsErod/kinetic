extends SceneTree
## Headless self test for scripts/game/spawn_system.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_spawn_system.gd (exits 0 on pass).

const SpawnSystem = preload("res://scripts/game/spawn_system.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _point(group: String, pos: Vector3, yaw := 0.0) -> Marker3D:
	var m := Marker3D.new()
	m.add_to_group(group)
	m.position = pos
	m.rotation.y = yaw
	root.add_child(m)
	return m


func _body(team: String, pos: Vector3, groups: Array = []) -> CharacterBody3D:
	var b := CharacterBody3D.new()
	if team != "":
		b.set_meta("team", team)
	for g in groups:
		b.add_to_group(g)
	b.position = pos
	root.add_child(b)
	return b


func _initialize() -> void:
	var ss: SpawnSystem = SpawnSystem.new()
	root.add_child(ss)
	await process_frame
	check(ss.is_in_group("spawn_system"), "joins group spawn_system")

	var lone := _body("red", Vector3.ZERO, ["player"])
	check(ss.spawn(lone) == null, "no spawn points returns null")
	lone.free()

	var r_near := _point("spawn_red", Vector3(0, 0, 0))
	var r_far := _point("spawn_red", Vector3(50, 0, 0), 1.0)
	var r_mid := _point("spawn_red", Vector3(20, 0, 0))
	var b_point := _point("spawn_blue", Vector3(-40, 0, 0))

	# Enemy near the origin: the far red point should win.
	var enemy := _body("blue", Vector3(2, 0, 0), ["team_blue"])
	var player := _body("red", Vector3(10, 5, 10), ["player"])
	player.velocity = Vector3(5, 5, 5)
	var spawned: Array = []
	ss.spawned.connect(func(b: Node3D, p: Node3D, t: String) -> void: spawned.append([b, p, t]))
	var ended: Array = []
	ss.protection_ended.connect(func(b: Node3D) -> void: ended.append(b))

	var used := ss.spawn(player)
	check(used == r_far, "picks spawn farthest from enemies")
	check(player.global_position.is_equal_approx(r_far.global_position), "body moved to spawn")
	check(is_equal_approx(player.global_rotation.y, 1.0), "body faces spawn yaw")
	check(player.velocity == Vector3.ZERO, "velocity zeroed")
	check(spawned.size() == 1 and spawned[0][2] == "red", "spawned signal with team")
	check(ss.is_protected(player), "protected after spawn")
	check(player.get_meta("spawn_protected") == true, "spawn_protected meta set")
	check(ss.damage_scale(player) == 0.0, "damage scale 0 while protected")

	# Move the enemy next to the far point: now the origin point is safest.
	enemy.global_position = Vector3(49, 0, 0)
	player.global_position = Vector3(100, 0, 100)
	check(ss.pick_spawn("red", player) == r_near, "re-evaluates when enemies move")

	# Dead enemies are ignored, so with no living enemy the least recently used point wins.
	enemy.set_meta("dead", true)
	var p1 := ss.pick_spawn("red", player)
	check(p1 != r_far, "least recently used preferred when no enemies")
	enemy.set_meta("dead", false)

	# Blocked point: a teammate standing on the best point pushes the pick elsewhere.
	enemy.global_position = Vector3(0, 0, 0)
	var mate := _body("red", r_far.global_position, ["team_red"])
	check(ss.pick_spawn("red", player) == r_mid, "blocked point skipped")
	mate.free()

	# Protection timer.
	ss.tick(1.0)
	check(ss.is_protected(player), "still protected after 1 s")
	check(absf(ss.time_left(player) - 1.0) < 0.001, "time_left counts down")
	ss.tick(1.5)
	check(not ss.is_protected(player), "protection expires")
	check(ended.size() == 1, "protection_ended emitted")
	check(ss.damage_scale(player) == 1.0, "damage scale back to 1")

	# Firing ends protection through game_events.
	var events := _EventBus.new()
	events.add_to_group("game_events")
	root.add_child(events)
	ss.connect_game_events()
	ss.spawn(player)
	check(ss.is_protected(player), "protected again")
	events.weapon_fired.emit(player)
	check(not ss.is_protected(player), "firing ends protection")

	# A game_events node added later (joining its group in _ready) is picked up too.
	var late := _LateBus.new()
	root.add_child(late)
	await process_frame
	ss.spawn(player)
	late.weapon_fired.emit(player)
	check(not ss.is_protected(player), "late game_events node connected")

	# Team with no points falls back to the other team's points.
	var blue_bot := _body("blue", Vector3(0, 0, 0))
	b_point.remove_from_group("spawn_blue")
	check(ss.spawn(blue_bot) != null, "fallback to other team's points")
	ss.fallback_to_any = false
	check(ss.pick_spawn("blue") == null, "no fallback when disabled")

	# Freed bodies drop out of the timer cleanly.
	ss.fallback_to_any = true
	b_point.add_to_group("spawn_blue")
	var temp := _body("blue", Vector3.ZERO)
	ss.spawn(temp)
	temp.free()
	ss.tick(0.1)
	check(ss.spawn(null) == null, "null body ignored")
	check(SpawnSystem.team_of(enemy) == "blue", "team_of reads meta")

	if failures == 0:
		print("TEST OK spawn_system")
		quit(0)
	else:
		print("TEST FAIL spawn_system: %d" % failures)
		quit(1)


class _EventBus:
	extends Node
	signal weapon_fired(shooter: Node)


class _LateBus:
	extends Node
	signal weapon_fired(shooter: Node)

	func _ready() -> void:
		add_to_group("game_events")
