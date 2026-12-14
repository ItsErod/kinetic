extends SceneTree
## Unit test for RangeChallengeScoring. Run with: godot -s godot/tests/unit/test_range_challenge_scoring.gd

var _failures: int = 0
var _checks: int = 0


func _init() -> void:
	_run()
	quit()


func _run() -> void:
	var script := load("res://godot/scripts/systems/range_challenge_scoring.gd")
	var node := Node3D.new()
	node.set_script(script)
	root.add_child(node)

	_check(node.has_method("start_challenge"), "has start_challenge")
	_check(node.has_method("shot_fired"), "has shot_fired")
	_check(node.has_method("hit_recorded"), "has hit_recorded")
	_check(node.has_method("calculate_score"), "has calculate_score")
	_check(node.has_signal("scored"), "has scored signal")

	_check(node.is_in_group("RangeChallengeScoring"), "joins RangeChallengeScoring group")

	var emissions: Array = []
	node.scored.connect(func(v: int) -> void: emissions.append(v))

	node.start_challenge()
	_check(emissions.size() == 1, "start_challenge emits scored once")

	emissions.clear()
	node.shot_fired(10.0)
	_check(emissions.size() == 1, "shot_fired emits scored")

	emissions.clear()
	node.hit_recorded()
	_check(emissions.size() == 1, "hit_recorded emits scored")

	# Deterministic accuracy check: 1 hit of 2 shots, no time/distance influence.
	var s2 := Node3D.new()
	s2.set_script(script)
	root.add_child(s2)
	s2.time_multiplier = 0.0
	s2.accuracy_multiplier = 1.0
	s2.distance_multiplier = 0.0
	s2.start_challenge()
	s2.shot_fired(10.0)
	s2.shot_fired(10.0)
	s2.hit_recorded()
	_check(s2.calculate_score() == 50, "accuracy 1/2 gives 50")

	# Perfect accuracy: 2 hits of 2 shots.
	var s3 := Node3D.new()
	s3.set_script(script)
	root.add_child(s3)
	s3.time_multiplier = 0.0
	s3.accuracy_multiplier = 1.0
	s3.distance_multiplier = 0.0
	s3.start_challenge()
	s3.shot_fired(5.0)
	s3.hit_recorded()
	s3.shot_fired(5.0)
	s3.hit_recorded()
	_check(s3.calculate_score() == 100, "accuracy 2/2 gives 100")

	# No shots fired: accuracy factor uses max(shots,1) so 0 hits -> 0.
	var s4 := Node3D.new()
	s4.set_script(script)
	root.add_child(s4)
	s4.time_multiplier = 0.0
	s4.accuracy_multiplier = 1.0
	s4.distance_multiplier = 0.0
	s4.start_challenge()
	_check(s4.calculate_score() == 0, "no shots gives 0 accuracy")

	# Distance factor: 1/distance * multiplier, no time/accuracy.
	var s5 := Node3D.new()
	s5.set_script(script)
	root.add_child(s5)
	s5.time_multiplier = 0.0
	s5.accuracy_multiplier = 0.0
	s5.distance_multiplier = 1.0
	s5.start_challenge()
	s5.shot_fired(2.0)
	_check(s5.calculate_score() == 50, "distance 1/2 gives 50")

	# Time factor decays with elapsed time.
	var s6 := Node3D.new()
	s6.set_script(script)
	root.add_child(s6)
	s6.time_multiplier = 1.0
	s6.accuracy_multiplier = 0.0
	s6.distance_multiplier = 0.0
	s6.start_challenge()
	var at_start: int = s6.calculate_score()
	_check(at_start >= 90 and at_start <= 100, "time factor near 100 right after start")

	node.queue_free()
	s2.queue_free()
	s3.queue_free()
	s4.queue_free()
	s5.queue_free()
	s6.queue_free()

	print("Checks: %d, Failures: %d" % [_checks, _failures])
	if _failures > 0:
		print("RESULT: FAIL")
	else:
		print("RESULT: PASS")


func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		print("FAIL: " + label)
