extends SceneTree
## Headless self test for scripts/ai/range_bot.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_range_bot.gd (exits 0 on pass).

const RangeBot = preload("res://scripts/ai/range_bot.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	floor_shape.shape = box
	floor_shape.position.y = -0.5
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)

	var path := Path3D.new()
	var curve := Curve3D.new()
	curve.add_point(Vector3(0, 0, 0))
	curve.add_point(Vector3(10, 0, 0))
	path.curve = curve
	path.position = Vector3(0, 0, 5)
	root.add_child(path)

	var bot: RangeBot = RangeBot.new()
	bot.rng_seed = 1234
	bot.respawn_time = 1.0
	bot.jump_interval_min = 0.4
	bot.jump_interval_max = 0.8
	root.add_child(bot)
	bot.set_patrol_path(path)
	await process_frame
	check(bot.is_in_group("range_bots") and bot.is_in_group("damageable"), "groups")
	check(bot.get_node_or_null("Collision") != null, "builds collision")
	check(bot.global_position.distance_to(Vector3(0, 0, 5)) < 0.3, "placed at path start")

	# Let real physics run: the bot should travel along the path, strafe off it, and jump.
	var max_x := 0.0
	var max_side := 0.0
	var max_y := 0.0
	for i in 240:
		await physics_frame
		max_x = maxf(max_x, bot.global_position.x)
		max_side = maxf(max_side, absf(bot.global_position.z - 5.0))
		max_y = maxf(max_y, bot.global_position.y)
	check(max_x > 3.0, "moves along the path, max x %.2f" % max_x)
	check(max_side > 0.3, "strafes sideways, max side %.2f" % max_side)
	check(max_side <= bot.strafe_range + 0.5, "strafe stays in range")
	check(max_y > 0.3, "jumps, max y %.2f" % max_y)

	# Ping-pong: drive the path logic past the end and back.
	bot._path_offset = 9.9
	bot._path_dir = 1.0
	bot._advance_path(0.1)
	check(bot._path_dir < 0.0, "turns around at the end of an open path")

	# Damage, headshot, death and respawn.
	var died_count := [0]
	var respawn_count := [0]
	bot.died.connect(func(_b: Node3D, _h: bool) -> void: died_count[0] += 1)
	bot.respawned.connect(func(_b: Node3D) -> void: respawn_count[0] += 1)
	check(bot.take_damage(30.0, Vector3.ZERO, false) == 30.0, "body shot deals full damage")
	check(bot.take_damage(30.0, Vector3.ZERO, true) == 60.0, "headshot doubles damage")
	check(is_equal_approx(bot.health, 10.0), "health 10 left")
	check(bot.take_damage(-5.0) == 0.0, "negative damage ignored")
	check(bot.take_damage(50.0) == 10.0, "overkill clamps to remaining health")
	check(bot.is_dead() and bot.get_meta("dead") == true, "dead after lethal damage")
	check(died_count[0] == 1, "died emitted once")
	check(bot.take_damage(10.0) == 0.0, "no damage while dead")
	bot.step(0.5)
	check(bot.is_dead(), "still down before respawn time")
	bot.step(0.6)
	check(not bot.is_dead() and bot.health == bot.max_health, "respawned with full health")
	check(respawn_count[0] == 1, "respawned emitted")
	check(bot.global_position.is_equal_approx(Vector3(0, 0, 5)), "respawns at path start")

	# Pathless bot strafes around its start point and the path can be freed safely.
	var loose: RangeBot = RangeBot.new()
	loose.rng_seed = 7
	loose.position = Vector3(30, 0, 30)
	root.add_child(loose)
	for i in 120:
		await physics_frame
	check(loose.global_position.distance_to(Vector3(30, loose.global_position.y, 30)) <= loose.strafe_range + 0.5, "pathless bot stays near home")
	path.free()
	bot.step(0.016)
	check(true, "step after path freed does not crash")

	if failures == 0:
		print("TEST OK range_bot")
		quit(0)
	else:
		print("TEST FAIL range_bot: %d" % failures)
		quit(1)
