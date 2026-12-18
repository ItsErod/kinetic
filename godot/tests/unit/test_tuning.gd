extends RefCounted


const Tuning = preload("res://scripts/tuning.gd")
const WeaponStats = preload("res://scripts/data/weapon_stats.gd")


func test_movement_speeds_positive() -> bool:
	if Tuning.SPRINT_SPEED <= 0.0:
		print("test_movement_speeds_positive: SPRINT_SPEED must be positive, got " + str(Tuning.SPRINT_SPEED))
		return false
	if Tuning.WALK_SPEED <= 0.0:
		print("test_movement_speeds_positive: WALK_SPEED must be positive, got " + str(Tuning.WALK_SPEED))
		return false
	return true


func test_sprint_faster_than_walk() -> bool:
	if Tuning.SPRINT_SPEED <= Tuning.WALK_SPEED:
		print("test_sprint_faster_than_walk: expected SPRINT_SPEED > WALK_SPEED, got " + str(Tuning.SPRINT_SPEED) + " vs " + str(Tuning.WALK_SPEED))
		return false
	return true


func test_gravity_and_jump_positive() -> bool:
	if Tuning.GRAVITY <= 0.0:
		print("test_gravity_and_jump_positive: GRAVITY must be positive, got " + str(Tuning.GRAVITY))
		return false
	if Tuning.JUMP_SPEED <= 0.0:
		print("test_gravity_and_jump_positive: JUMP_SPEED must be positive, got " + str(Tuning.JUMP_SPEED))
		return false
	if Tuning.AIR_ACCEL <= 0.0 or Tuning.GROUND_ACCEL <= 0.0:
		print("test_gravity_and_jump_positive: accel values must be positive, got " + str(Tuning.AIR_ACCEL) + " and " + str(Tuning.GROUND_ACCEL))
		return false
	if Tuning.JUMP_BUFFER <= 0.0 or Tuning.COYOTE_TIME <= 0.0:
		print("test_gravity_and_jump_positive: jump buffer and coyote time must be positive, got " + str(Tuning.JUMP_BUFFER) + " and " + str(Tuning.COYOTE_TIME))
		return false
	return true


func test_gun_numbers_positive() -> bool:
	if Tuning.GUN_RPM <= 0.0:
		print("test_gun_numbers_positive: GUN_RPM must be positive, got " + str(Tuning.GUN_RPM))
		return false
	if Tuning.GUN_MAG <= 0:
		print("test_gun_numbers_positive: GUN_MAG must be positive, got " + str(Tuning.GUN_MAG))
		return false
	if Tuning.GUN_DAMAGE <= 0.0:
		print("test_gun_numbers_positive: GUN_DAMAGE must be positive, got " + str(Tuning.GUN_DAMAGE))
		return false
	if Tuning.GUN_RANGE <= 0.0:
		print("test_gun_numbers_positive: GUN_RANGE must be positive, got " + str(Tuning.GUN_RANGE))
		return false
	if Tuning.GUN_RELOAD <= 0.0:
		print("test_gun_numbers_positive: GUN_RELOAD must be positive, got " + str(Tuning.GUN_RELOAD))
		return false
	return true


func test_recoil_not_negative() -> bool:
	if Tuning.RECOIL_PITCH_DEG < 0.0 or Tuning.RECOIL_YAW_DEG < 0.0:
		print("test_recoil_not_negative: recoil degrees must not be negative, got " + str(Tuning.RECOIL_PITCH_DEG) + " and " + str(Tuning.RECOIL_YAW_DEG))
		return false
	if Tuning.RECOIL_RETURN <= 0.0 or Tuning.RECOIL_RESET_TIME <= 0.0 or Tuning.RECOIL_JITTER_DEG < 0.0:
		print("test_recoil_not_negative: recoil return, reset time and jitter must be positive, got " + str(Tuning.RECOIL_RETURN) + ", " + str(Tuning.RECOIL_RESET_TIME) + ", " + str(Tuning.RECOIL_JITTER_DEG))
		return false
	if Tuning.RECOIL_PATTERN_LOOP_FROM < 1 or Tuning.RECOIL_PATTERN_LOOP_FROM > Tuning.RECOIL_PATTERN.size():
		print("test_recoil_not_negative: RECOIL_PATTERN_LOOP_FROM must be inside the pattern, got " + str(Tuning.RECOIL_PATTERN_LOOP_FROM) + " for size " + str(Tuning.RECOIL_PATTERN.size()))
		return false
	for entry in Tuning.RECOIL_PATTERN:
		if entry.y < 0.0:
			print("test_recoil_not_negative: pattern pitch must not be negative, got " + str(entry))
			return false
	return true


func test_fire_interval_matches_rpm() -> bool:
	if not is_finite(Tuning.GUN_RPM) or Tuning.GUN_RPM <= 0.0:
		print("test_fire_interval_matches_rpm: GUN_RPM must be finite and positive")
		return false
	var stats := WeaponStats.new()
	stats.fire_rate_rpm = Tuning.GUN_RPM
	var interval: float = stats.seconds_per_shot()
	if not is_finite(interval) or interval <= 0.0:
		print("test_fire_interval_matches_rpm: fire interval must be positive, got " + str(interval))
		return false
	var expected: float = 60.0 / Tuning.GUN_RPM
	if not is_equal_approx(interval, expected):
		print("test_fire_interval_matches_rpm: recomputed interval " + str(interval) + " does not match " + str(expected))
		return false
	return true


func test_slide_and_wall_run_bounds() -> bool:
	if Tuning.SLIDE_BURST <= 0.0 or Tuning.SLIDE_MAX_TIME <= 0.0 or Tuning.SLIDE_FRICTION <= 0.0:
		print("test_slide_and_wall_run_bounds: slide values must be positive, got " + str(Tuning.SLIDE_BURST) + ", " + str(Tuning.SLIDE_MAX_TIME) + ", " + str(Tuning.SLIDE_FRICTION))
		return false
	if Tuning.SLIDE_MIN_ENTER <= Tuning.SLIDE_MIN_KEEP:
		print("test_slide_and_wall_run_bounds: SLIDE_MIN_ENTER should exceed SLIDE_MIN_KEEP, got " + str(Tuning.SLIDE_MIN_ENTER) + " vs " + str(Tuning.SLIDE_MIN_KEEP))
		return false
	if Tuning.WALL_RUN_MIN_SPEED <= 0.0 or Tuning.WALL_RUN_MAX <= 0.0:
		print("test_slide_and_wall_run_bounds: wall run speeds must be positive, got " + str(Tuning.WALL_RUN_MIN_SPEED) + ", " + str(Tuning.WALL_RUN_MAX))
		return false
	if Tuning.BHOP_FRICTION_SCALE <= 0.0 or Tuning.BHOP_FRICTION_SCALE > Tuning.GROUND_FRICTION:
		print("test_slide_and_wall_run_bounds: bhop friction scale must be positive and below ground friction, got " + str(Tuning.BHOP_FRICTION_SCALE) + " vs " + str(Tuning.GROUND_FRICTION))
		return false
	return true


func test_body_dimensions_and_script_loads() -> bool:
	if Tuning.STAND_HEIGHT <= 0.0 or Tuning.RADIUS <= 0.0:
		print("test_body_dimensions_and_script_loads: height and radius must be positive, got " + str(Tuning.STAND_HEIGHT) + ", " + str(Tuning.RADIUS))
		return false
	if Tuning.CROUCH_HEIGHT >= Tuning.STAND_HEIGHT:
		print("test_body_dimensions_and_script_loads: crouch height should be below stand height, got " + str(Tuning.CROUCH_HEIGHT) + " vs " + str(Tuning.STAND_HEIGHT))
		return false
	if Tuning.EYE_STAND <= 0.0 or Tuning.EYE_STAND > Tuning.STAND_HEIGHT:
		print("test_body_dimensions_and_script_loads: stand eye height must be inside the body, got " + str(Tuning.EYE_STAND) + " vs " + str(Tuning.STAND_HEIGHT))
		return false
	if Tuning.EYE_SLIDE >= Tuning.EYE_STAND:
		print("test_body_dimensions_and_script_loads: slide eye height should be below stand eye height, got " + str(Tuning.EYE_SLIDE) + " vs " + str(Tuning.EYE_STAND))
		return false
	if Tuning.MOUSE_SENSITIVITY <= 0.0 or Tuning.BASE_FOV <= 0.0:
		print("test_body_dimensions_and_script_loads: sensitivity and fov must be positive, got " + str(Tuning.MOUSE_SENSITIVITY) + ", " + str(Tuning.BASE_FOV))
		return false
	var node = Node.new()
	if node == null:
		print("test_body_dimensions_and_script_loads: could not create a Node")
		return false
	node.free()
	return true
