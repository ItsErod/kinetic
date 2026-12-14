extends SceneTree

## Unit test for bot navigation tuning. Run via: godot --headless -s godot/tests/unit/test_bot_nav_tuning.gd

var _failures: int = 0
var _tests_run: int = 0

func _initialize() -> void:
	_tests_run = 0
	_failures = 0
	print("=== Bot Navigation Tuning Unit Tests ===")
	_test_exports_default()
	_test_apply_settings_null()
	_test_apply_settings_valid()
	_test_apply_settings_custom()
	_test_signal_emission()
	_test_patrol_radius()
	_test_obstacle_avoidance()
	_test_pathfinding_speed()
	print("=== Results: %d tests, %d failures ===" % [_tests_run, _failures])
	if _failures > 0:
		quit(1)
	else:
		quit(0)


func _check(cond: bool, msg: String) -> void:
	_tests_run += 1
	if not cond:
		_failures += 1
		printerr("FAIL: " + msg)
	else:
		print("PASS: " + msg)


func _load_script() -> GDScript:
	var path := "res://godot/scripts/ai/nav_tuning.gd"
	if not FileAccess.file_exists(path):
		push_error("Cannot find nav_tuning.gd at " + path)
		return null
	var res := load(path)
	if res == null:
		push_error("Failed to load nav_tuning.gd")
		return null
	return res


func _instantiate() -> Node3D:
	var script := _load_script()
	if script == null:
		return null
	var node := Node3D.new()
	node.set_script(script)
	root.add_child(node)
	await process_frame
	return node


func _test_exports_default() -> void:
	var node := await _instantiate()
	if node == null:
		_check(false, "instantiate for default exports")
		return
	_check(absf(node.pathfinding_speed - 1.0) < 0.001, "default pathfinding_speed is 1.0")
	_check(absf(node.obstacle_avoidance - 5.0) < 0.001, "default obstacle_avoidance is 5.0")
	_check(absf(node.patrol_radius - 10.0) < 0.001, "default patrol_radius is 10.0")
	node.queue_free()


func _test_apply_settings_null() -> void:
	var node := await _instantiate()
	if node == null:
		_check(false, "instantiate for null apply")
		return
	node.apply_settings(null)
	_check(true, "apply_settings(null) returns without error")
	node.queue_free()


func _test_apply_settings_valid() -> void:
	var node := await _instantiate()
	if node == null:
		_check(false, "instantiate for valid apply")
		return
	var agent := NavigationAgent3D.new()
	root.add_child(agent)
	await process_frame
	agent.speed = 0.0
	agent.radius = 0.0
	node.apply_settings(agent)
	_check(absf(agent.speed - node.pathfinding_speed) < 0.001, "agent.speed matches pathfinding_speed")
	_check(agent.avoidance_enabled == true, "agent.avoidance_enabled is true")
	_check(absf(agent.radius - node.obstacle_avoidance) < 0.001, "agent.radius matches obstacle_avoidance")
	agent.queue_free()
	node.queue_free()


func _test_apply_settings_custom() -> void:
	var node := await _instantiate()
	if node == null:
		_check(false, "instantiate for custom apply")
		return
	node.pathfinding_speed = 2.5
	node.obstacle_avoidance = 3.0
	var agent := NavigationAgent3D.new()
	root.add_child(agent)
	await process_frame
	node.apply_settings(agent)
	_check(absf(agent.speed - 2.5) < 0.001, "custom speed 2.5 applied")
	_check(absf(agent.radius - 3.0) < 0.001, "custom radius 3.0 applied")
	agent.queue_free()
	node.queue_free()


func _test_signal_emission() -> void:
	var node := await _instantiate()
	if node == null:
		_check(false, "instantiate for signal test")
		return
	var has_signal := node.has_signal("navigation_updated")
	_check(has_signal, "nav_tuning has navigation_updated signal")
	if has_signal:
		var emitted := false
		node.navigation_updated.connect(func(_v): emitted = true)
		node.emit_signal("navigation_updated", 1.0)
		await process_frame
		_check(emitted, "navigation_updated signal was emitted")
	node.queue_free()


func _test_patrol_radius() -> void:
	var node := await _instantiate()
	if node == null:
		_check(false, "instantiate for patrol radius")
		return
	node.patrol_radius = 25.0
	_check(absf(node.patrol_radius - 25.0) < 0.001, "patrol_radius set to 25.0")
	node.patrol_radius = 0.5
	_check(absf(node.patrol_radius - 0.5) < 0.001, "patrol_radius set to 0.5")
	node.queue_free()


func _test_obstacle_avoidance() -> void:
	var node := await _instantiate()
	if node == null:
		_check(false, "instantiate for obstacle avoidance")
		return
	node.obstacle_avoidance = 12.0
	_check(absf(node.obstacle_avoidance - 12.0) < 0.001, "obstacle_avoidance set to 12.0")
	node.queue_free()


func _test_pathfinding_speed() -> void:
	var node := await _instantiate()
	if node == null:
		_check(false, "instantiate for pathfinding speed")
		return
	node.pathfinding_speed = 3.5
	_check(absf(node.pathfinding_speed - 3.5) < 0.001, "pathfinding_speed set to 3.5")
	node.queue_free()
