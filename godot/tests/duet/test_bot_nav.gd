extends SceneTree
## Headless self test for scripts/ai/bot_nav.gd (with scripts/ai/range_bot.gd as the driven bot).
## Run: godot --headless --path godot -s res://tests/duet/test_bot_nav.gd (exits 0 on pass).

const BotNav = preload("res://scripts/ai/bot_nav.gd")
const RangeBot = preload("res://scripts/ai/range_bot.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _marker(group: String, pos: Vector3, yaw_deg: float = 0.0) -> Node3D:
	var n := Marker3D.new()
	n.add_to_group(group)
	root.add_child(n)
	n.global_position = pos
	n.rotation_degrees.y = yaw_deg
	return n


func _run() -> void:
	await process_frame
	# Code-only graph, no physics.
	var nav: BotNav = BotNav.new()
	nav.check_line_of_sight = false
	nav.link_distance = 11.0
	root.add_child(nav)
	check(nav.is_in_group("bot_nav"), "joins group bot_nav")
	check(nav.point_count() == 0, "empty graph")
	check(nav.find_route(Vector3.ZERO, Vector3(5, 0, 0)).is_empty(), "no route without waypoints")
	var a := nav.add_waypoint(Vector3(0, 0, 0))
	var b := nav.add_waypoint(Vector3(10, 0, 0))
	var c := nav.add_waypoint(Vector3(20, 0, 0))
	nav.add_waypoint(Vector3(20, 0, 10))
	check(nav.astar.are_points_connected(a, b) and nav.astar.are_points_connected(b, c), "near points linked")
	check(not nav.astar.are_points_connected(a, c), "far points not linked")
	var route := nav.find_route(Vector3(-1, 0, 0), Vector3(21, 0, 9))
	check(route.size() == 6, "route from, 4 waypoints, to; got %d" % route.size())
	check(route[0] == Vector3(-1, 0, 0) and route[route.size() - 1] == Vector3(21, 0, 9), "route ends")
	check(absf(BotNav.route_length(PackedVector3Array([Vector3.ZERO, Vector3(3, 0, 4)])) - 5.0) < 0.001, "route_length")

	# Cover by facing: wall is at -Z of the cover node.
	var safe_id := nav.add_waypoint(Vector3(10, 0, 8), true, Vector3(0, 0, -1))
	var open_id := nav.add_waypoint(Vector3(0, 0, 8), true, Vector3(0, 0, 1))
	var threat := Vector3(10, 0, -20)
	check(nav.cover_count() == 2, "two cover spots")
	check(nav.is_cover_safe(safe_id, threat), "cover facing the threat is safe")
	check(not nav.is_cover_safe(open_id, threat), "cover facing away is not safe")
	check(not nav.is_cover_safe(a, threat), "plain waypoint is not cover")
	check(not nav.is_cover_safe(safe_id, Vector3(10, 0, 4)), "too close to the threat")
	check(nav.pick_cover(Vector3(0, 0, 0), threat) == safe_id, "pick_cover finds the safe spot")
	check(nav.pick_cover(Vector3(0, 0, 0), Vector3(0, 0, 40)) == open_id, "other side flips the pick")
	nav.queue_free()

	# Group waypoints and line of sight against a wall.
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1, 4, 6)
	cs.shape = box
	wall.add_child(cs)
	root.add_child(wall)
	wall.global_position = Vector3(5, 2, 30)
	_marker("bot_waypoints", Vector3(0, 0, 30))
	_marker("bot_waypoints", Vector3(10, 0, 30))
	_marker("bot_waypoints", Vector3(5, 0, 36))
	_marker("bot_cover", Vector3(6.2, 0, 30), 90.0)  # -Z of yaw 90 points at -X, the wall side
	await physics_frame
	await physics_frame
	var nav2: BotNav = BotNav.new()
	nav2.link_distance = 11.0
	nav2.min_threat_distance = 3.0
	root.add_child(nav2)
	check(nav2.point_count() == 4 and nav2.cover_count() == 1, "group nodes read, got %d" % nav2.point_count())
	var w0 := nav2.astar.get_closest_point(Vector3(0, 0, 30))
	var w1 := nav2.astar.get_closest_point(Vector3(10, 0, 30))
	check(not nav2.astar.are_points_connected(w0, w1), "wall blocks the direct link")
	var r2 := nav2.find_route(Vector3(0, 0, 30), Vector3(10, 0, 30))
	check(r2.size() >= 3, "route goes around the wall")
	var cover2 := nav2.pick_cover(Vector3(10, 0, 30), Vector3(-6, 0, 30))
	check(cover2 >= 0, "cover found behind the wall")

	# Driving a range bot.
	var bot: RangeBot = RangeBot.new()
	bot.rng_seed = 5
	root.add_child(bot)
	bot.global_position = Vector3(10, 0, 30)
	var routes: Array = []
	nav2.route_assigned.connect(func(_b: Node3D, pts: PackedVector3Array) -> void: routes.append(pts))
	var covers: Array = []
	nav2.cover_chosen.connect(func(_b: Node3D, p: Vector3) -> void: covers.append(p))
	nav2.drive(bot)
	check(nav2.driven_bots() == [bot], "bot driven")
	var before := bot.global_position
	nav2.tick(0.016)
	check(routes.size() == 1, "wander route assigned")
	check(nav2.mode_of(bot) == "wander", "mode wander")
	check(bot.get_patrol_path() != null, "bot got a path")
	check(bot.global_position.distance_to(before) < 0.01, "bot not teleported by the new route")

	var player := Node3D.new()
	player.add_to_group("player")
	root.add_child(player)
	player.global_position = Vector3(-6, 0, 30)
	bot.take_damage(10.0, Vector3(10, 1, 30), false)
	check(covers.size() == 1, "damage sends the bot to cover")
	check(nav2.mode_of(bot) == "cover", "mode cover")
	bot.global_position = covers[0]
	nav2.tick(0.016)
	check(nav2.mode_of(bot) == "hold", "holds in cover on arrival")
	nav2.tick(nav2.cover_hold_time + 0.1)
	nav2.tick(0.016)
	check(nav2.mode_of(bot) == "wander", "wanders again after holding")

	bot.queue_free()
	await process_frame
	check(nav2.driven_bots().is_empty(), "freed bot released")

	nav2.queue_free()
	wall.queue_free()
	player.queue_free()
	if failures == 0:
		print("TEST OK test_bot_nav")
	quit(0 if failures == 0 else 1)
