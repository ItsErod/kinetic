extends RefCounted

const SlideHop = preload("res://scripts/player/abilities/slide_hop.gd")
const HopTuning = preload("res://scripts/player/abilities/slide_hop_tuning.gd")
const Slide = preload("res://scripts/player/abilities/slide.gd")
const Tuning = preload("res://scripts/tuning.gd")

# Keep instances outside the tree. Input transitions need scene-level coverage.
func test_slide_duration_default() -> bool:
	var hop = SlideHop.new()
	var passed := is_equal_approx(hop.slide_hop_duration, 0.2)
	hop.free()
	return passed

func test_hop_height_default() -> bool:
	var tuning = HopTuning.new()
	var passed := is_equal_approx(tuning.slide_hop_jump_height, 5.0)
	tuning.free()
	return passed

func test_duration_and_height_are_configurable() -> bool:
	var hop = SlideHop.new()
	var tuning = HopTuning.new()
	hop.slide_hop_duration = 0.4
	tuning.slide_hop_jump_height = 3.0
	var passed := is_equal_approx(hop.slide_hop_duration, 0.4)
	passed = passed and is_equal_approx(tuning.slide_hop_jump_height, 3.0)
	hop.free()
	tuning.free()
	return passed

func test_cooldown_defaults() -> bool:
	var hop = SlideHop.new()
	var tuning = HopTuning.new()
	var passed := is_equal_approx(hop.slide_hop_cooldown, 1.5)
	passed = passed and is_equal_approx(tuning.slide_hop_cooldown, 2.0)
	passed = passed and hop.slide_hop_cooldown > hop.slide_hop_duration
	hop.free()
	tuning.free()
	return passed

func test_initial_state_is_idle() -> bool:
	var hop = SlideHop.new()
	var passed: bool = not hop.is_sliding and not hop.is_hopping
	passed = passed and is_zero_approx(hop.last_slide_hop_time)
	passed = passed and hop.slide_hop_effect == null
	hop.free()
	return passed

func test_hop_requires_sliding() -> bool:
	var hop = SlideHop.new()
	hop.start_slide_hop()
	var passed: bool = not hop.is_hopping and not hop.is_sliding
	hop.free()
	return passed

func test_active_hop_cannot_restart() -> bool:
	var hop = SlideHop.new()
	hop.is_sliding = true
	hop.is_hopping = true
	hop.start_slide_hop()
	var passed: bool = hop.is_hopping and hop.is_sliding
	hop.free()
	return passed

func _check_velocity(initial: Vector3, expected: Vector3) -> bool:
	var slide = Slide.new()
	var body := CharacterBody3D.new()
	body.velocity = initial
	slide._slide_hop(body)
	var passed := body.velocity.is_equal_approx(expected)
	body.free()
	slide.free()
	return passed

func test_hop_boost_preserves_direction() -> bool:
	var speed: float = Tuning.SLIDE_MIN_ENTER
	var direction := Vector3(0.6, 0.0, -0.8)
	var expected: Vector3 = direction * (speed + Tuning.SLIDE_HOP_BOOST)
	expected.y = Tuning.JUMP_SPEED
	return _check_velocity(direction * speed + Vector3.DOWN, expected)

func test_hop_boost_stops_at_cap() -> bool:
	var speed: float = Tuning.SLIDE_HOP_MAX_SPEED - Tuning.SLIDE_HOP_BOOST / 2.0
	return _check_velocity(Vector3(speed, -2.0, 0.0),
		Vector3(Tuning.SLIDE_HOP_MAX_SPEED, Tuning.JUMP_SPEED, 0.0))

func test_hop_preserves_speed_above_cap() -> bool:
	var speed: float = Tuning.SLIDE_HOP_MAX_SPEED + Tuning.SLIDE_HOP_BOOST
	return _check_velocity(Vector3(0.0, 2.0, -speed),
		Vector3(0.0, Tuning.JUMP_SPEED, -speed))

func test_stationary_hop_only_adds_vertical_velocity() -> bool:
	return _check_velocity(Vector3.ZERO, Vector3(0.0, Tuning.JUMP_SPEED, 0.0))
