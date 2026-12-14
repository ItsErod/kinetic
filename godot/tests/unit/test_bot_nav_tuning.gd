extends RefCounted

const NavTuning = preload("res://scripts/ai/nav_tuning.gd")
const BotNav = preload("res://scripts/ai/bot_nav.gd")

func test_tuning_defaults() -> bool:
	var tuning = NavTuning.new()
	var ok: bool = is_equal_approx(tuning.pathfinding_speed, 1.0)
	ok = ok and is_equal_approx(tuning.obstacle_avoidance, 5.0)
	ok = ok and is_equal_approx(tuning.patrol_radius, 10.0)
	tuning.free()
	return ok

func test_tuning_instances_are_independent() -> bool:
	var changed = NavTuning.new()
	var original = NavTuning.new()
	changed.pathfinding_speed = 2.0
	changed.obstacle_avoidance = 3.0
	changed.patrol_radius = 20.0
	var ok: bool = is_equal_approx(changed.pathfinding_speed, 2.0)
	ok = ok and is_equal_approx(changed.obstacle_avoidance, 3.0)
	ok = ok and is_equal_approx(changed.patrol_radius, 20.0)
	ok = ok and is_equal_approx(original.pathfinding_speed, 1.0)
	ok = ok and is_equal_approx(original.obstacle_avoidance, 5.0)
	ok = ok and is_equal_approx(original.patrol_radius, 10.0)
	changed.free()
	original.free()
	return ok

func test_null_agent_is_safe() -> bool:
	var tuning = NavTuning.new()
	tuning.apply_settings(null)
	var ok: bool = is_equal_approx(tuning.pathfinding_speed, 1.0)
	tuning.free()
	return ok

func test_link_distance_controls_routes() -> bool:
	var nav = BotNav.new()
	nav.check_line_of_sight = false
	nav.link_distance = 4.0
	nav.add_waypoint(Vector3.ZERO)
	nav.add_waypoint(Vector3(5, 0, 0))
	var ok: bool = nav.find_route(Vector3.ZERO, Vector3(5, 0, 0)).is_empty()
	nav.link_distance = 5.0
	nav.link_all()
	var route: PackedVector3Array = nav.find_route(Vector3.ZERO, Vector3(5, 0, 0))
	ok = ok and route == PackedVector3Array([Vector3.ZERO, Vector3(5, 0, 0)])
	nav.free()
	return ok

func test_threat_distance_controls_cover_choice() -> bool:
	var nav = BotNav.new()
	nav.check_line_of_sight = false
	var id: int = nav.add_waypoint(Vector3.ZERO, true, Vector3.RIGHT)
	nav.min_threat_distance = 6.0
	var ok: bool = nav.pick_cover(Vector3.ZERO, Vector3(5, 0, 0)) == -1
	nav.min_threat_distance = 5.0
	ok = ok and nav.pick_cover(Vector3.ZERO, Vector3(5, 0, 0)) == id
	nav.free()
	return ok

func test_cover_must_face_threat() -> bool:
	var nav = BotNav.new()
	nav.check_line_of_sight = false
	var id: int = nav.add_waypoint(Vector3.ZERO, true, Vector3.RIGHT)
	var ok: bool = nav.is_cover_safe(id, Vector3(10, 0, 0))
	ok = ok and not nav.is_cover_safe(id, Vector3(-10, 0, 0))
	nav.free()
	return ok

func test_route_length_math() -> bool:
	var points := PackedVector3Array([Vector3.ZERO, Vector3(3, 0, 4), Vector3(3, 12, 4)])
	return is_zero_approx(BotNav.route_length(PackedVector3Array())) \
		and is_zero_approx(BotNav.route_length(PackedVector3Array([Vector3.ONE]))) \
		and is_equal_approx(BotNav.route_length(points), 17.0)

func test_untracked_bot_emits_no_navigation_updates() -> bool:
	# Successful updates read global_position and require a scene tree.
	var nav = BotNav.new()
	var bot := Node3D.new()
	var updates: Array = []
	nav.route_assigned.connect(func(_bot: Node3D, points: PackedVector3Array) -> void: updates.append(points))
	nav.cover_chosen.connect(func(_bot: Node3D, point: Vector3) -> void: updates.append(point))
	var sent: bool = nav.send_to(bot, Vector3(5, 0, 0))
	var ok: bool = not sent and updates.is_empty() and nav.driven_bots().is_empty()
	nav.free()
	bot.free()
	return ok
