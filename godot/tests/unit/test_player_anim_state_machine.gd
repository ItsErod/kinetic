extends RefCounted

const Controller = preload("res://scripts/game/anim_controller.gd")
const AnimTuning = preload("res://scripts/game/anim_tuning.gd")


func test_default_idle() -> bool:
	return Controller.pick_state({}) == "idle"


func test_locomotion_transitions() -> bool:
	var controller = Controller.new()
	var passed: bool = controller.state == "idle"
	passed = passed and controller.update({"speed": AnimTuning.IDLE_SPEED}, 0.0) == "walk"
	passed = passed and controller.update({"speed": AnimTuning.SPRINT_SPEED_MIN}, 0.0) == "sprint"
	passed = passed and controller.update({"speed": 0.0}, 0.0) == "idle"
	controller.free()
	return passed


func test_sprint_input_overrides_speed() -> bool:
	return (Controller.pick_state({"speed": AnimTuning.IDLE_SPEED, "sprinting": true}) == "sprint"
		and Controller.pick_state({"speed": AnimTuning.SPRINT_SPEED_MIN, "sprinting": false}) == "walk")


func test_jump_to_fall_boundary() -> bool:
	var inputs := {"on_floor": false, "vertical_speed": AnimTuning.JUMP_RISE_SPEED + 0.01}
	var passed: bool = Controller.pick_state(inputs) == "jump"
	inputs["vertical_speed"] = AnimTuning.JUMP_RISE_SPEED
	return passed and Controller.pick_state(inputs) == "fall"


func test_slide_overrides_crouch_and_sprint() -> bool:
	var inputs := {"crouched": true, "sprinting": true, "speed": AnimTuning.SPRINT_SPEED_MIN}
	var passed: bool = Controller.pick_state(inputs) == "crouch"
	inputs["sliding"] = true
	return passed and Controller.pick_state(inputs) == "slide"


func test_wallrun_sides_and_release() -> bool:
	var inputs := {"on_floor": false, "wallrun_side": -1.0}
	var passed: bool = Controller.pick_state(inputs) == "wallrun_left"
	inputs["wallrun_side"] = 1.0
	passed = passed and Controller.pick_state(inputs) == "wallrun_right"
	inputs["wallrunning"] = false
	return passed and Controller.pick_state(inputs) == "fall"


func test_vault_mantle_boundary() -> bool:
	var inputs := {"mantling": true, "mantle_height": AnimTuning.VAULT_MAX_HEIGHT}
	var passed: bool = Controller.pick_state(inputs) == "vault"
	inputs["mantle_height"] = AnimTuning.VAULT_MAX_HEIGHT + 0.01
	return passed and Controller.pick_state(inputs) == "mantle"


func test_ledge_overrides_other_movement() -> bool:
	return Controller.pick_state({"ledge": true, "vaulting": true, "sliding": true}) == "ledge_hang"


func test_cycle_rates_and_limits() -> bool:
	return (is_equal_approx(Controller.cycle_rate("walk", AnimTuning.WALK_CYCLE_SPEED), 1.0)
		and is_equal_approx(Controller.cycle_rate("sprint", AnimTuning.SPRINT_CYCLE_SPEED), 1.0)
		and is_equal_approx(Controller.cycle_rate("walk", 0.0), AnimTuning.CYCLE_RATE_MIN)
		and is_equal_approx(Controller.cycle_rate("walk", 1000.0), AnimTuning.CYCLE_RATE_MAX)
		and is_zero_approx(Controller.cycle_rate("crouch", 0.0)))


func test_playback_speed_multiplier() -> bool:
	# Speed is a regular field, and blending uses constants, neither is exported.
	var controller = Controller.new()
	var passed: bool = is_equal_approx(controller.debug_speed, 1.0)
	controller.debug_speed = 0.5
	controller.update({"speed": AnimTuning.WALK_CYCLE_SPEED}, 0.2)
	passed = passed and is_equal_approx(controller.last_delta, 0.1)
	passed = passed and is_equal_approx(float(controller.get("parameters/walk/scale/scale")), 0.5)
	controller.free()
	return passed


func test_landing_returns_to_locomotion() -> bool:
	var controller = Controller.new()
	var passed: bool = controller.update({"on_floor": false, "vertical_speed": -1.0}, 0.0) == "fall"
	var grounded := {"on_floor": true, "speed": AnimTuning.WALK_CYCLE_SPEED}
	passed = passed and controller.update(grounded, AnimTuning.LAND_TIME) == "land"
	passed = passed and controller.update(grounded, 0.0) == "walk"
	controller.free()
	return passed


func test_blend_durations() -> bool:
	if AnimTuning.XFADE_DEFAULT <= 0.0:
		return false
	for state in AnimTuning.STATES:
		var duration := float(AnimTuning.XFADE.get(state, AnimTuning.XFADE_DEFAULT))
		if not is_finite(duration) or duration <= 0.0:
			return false
	return float(AnimTuning.XFADE["slide"]) < float(AnimTuning.XFADE["idle"])
