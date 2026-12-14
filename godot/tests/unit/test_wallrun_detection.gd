extends RefCounted

const Detection = preload("res://scripts/player/abilities/wallrun_detection.gd")

# Stay outside the tree. Actual collision and positive detection need a scene.
func test_detection_range_default() -> bool:
	var detector = Detection.new()
	var passed := is_equal_approx(detector.wall_check_distance, 0.5)
	detector.free()
	return passed


func test_detection_radius_default() -> bool:
	var detector = Detection.new()
	var passed := is_equal_approx(detector.wall_check_radius, 0.1)
	detector.free()
	return passed


func test_detection_sensitivity_default() -> bool:
	var detector = Detection.new()
	var passed := is_equal_approx(detector.wallrun_detection_threshold, 0.8)
	detector.free()
	return passed


func test_detection_settings_are_configurable() -> bool:
	var detector = Detection.new()
	detector.wall_check_distance = 1.5
	detector.wall_check_radius = 0.2
	detector.wallrun_detection_threshold = 0.6
	var passed := is_equal_approx(detector.wall_check_distance, 1.5)
	passed = passed and is_equal_approx(detector.wall_check_radius, 0.2)
	passed = passed and is_equal_approx(detector.wallrun_detection_threshold, 0.6)
	detector.free()
	return passed


func test_settings_are_independent_per_instance() -> bool:
	var first = Detection.new()
	var second = Detection.new()
	first.wall_check_distance = 2.0
	first.wall_check_radius = 0.3
	first.wallrun_detection_threshold = 0.4
	var passed := is_equal_approx(second.wall_check_distance, 0.5)
	passed = passed and is_equal_approx(second.wall_check_radius, 0.1)
	passed = passed and is_equal_approx(second.wallrun_detection_threshold, 0.8)
	first.free()
	second.free()
	return passed


func test_no_raycast_reports_no_wall() -> bool:
	var detector = Detection.new()
	var passed: bool = detector.raycast == null
	passed = passed and not detector.check_for_wall()
	detector.free()
	return passed


func test_no_raycast_emits_no_detection_signal() -> bool:
	var detector = Detection.new()
	var emissions: Array[int] = [0]
	detector.wallrun_possible.connect(func() -> void: emissions[0] += 1)
	detector._process(0.0)
	detector._process(0.016)
	var passed: bool = emissions[0] == 0
	detector.free()
	return passed


# Check the documented dot-product math, without simulating a collision.
func test_direction_math_and_sensitivity() -> bool:
	var detector = Detection.new()
	var threshold: float = detector.wallrun_detection_threshold
	var forward_dot := absf(Vector3.FORWARD.dot(Vector3.BACK))
	var sideways_dot := absf(Vector3.RIGHT.dot(Vector3.BACK))
	var diagonal_dot := absf(Vector3(1.0, 0.0, -1.0).normalized().dot(Vector3.BACK))
	var passed: bool = forward_dot > threshold and sideways_dot < threshold
	passed = passed and diagonal_dot < threshold
	detector.wallrun_detection_threshold = 0.6
	passed = passed and diagonal_dot > detector.wallrun_detection_threshold
	detector.free()
	return passed
