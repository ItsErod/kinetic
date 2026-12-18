extends RefCounted

const Carbine = preload("res://scripts/weapons/carbine_stats.gd")

# Carbine currently declares no change signals or setters.
# Signal emission cannot be tested until the production script provides it.

func test_accuracy_defaults() -> bool:
	var stats = Carbine.new()
	return is_equal_approx(stats.spread, 0.015) and is_equal_approx(stats.recoil, 0.12)

func test_fire_rate_default() -> bool:
	var stats = Carbine.new()
	return is_equal_approx(stats.fire_rate, 8.0)

func test_reload_defaults() -> bool:
	var stats = Carbine.new()
	return is_equal_approx(stats.reload_time, 2.1) and stats.magazine_size == 30

func test_damage_defaults() -> bool:
	var stats = Carbine.new()
	return is_equal_approx(stats.damage, 28.0) and is_equal_approx(stats.headshot_mult, 1.5)

func test_range_and_armor_defaults() -> bool:
	var stats = Carbine.new()
	return is_equal_approx(stats.range_m, 120.0) and is_equal_approx(stats.armor_pen, 0.45)

func test_weight_default() -> bool:
	var stats = Carbine.new()
	return is_equal_approx(stats.weight, 1.8)

func test_movement_and_aim_defaults() -> bool:
	var stats = Carbine.new()
	return stats.move_usable and stats.crouch_usable and stats.aim_usable

func test_restricted_action_defaults() -> bool:
	var stats = Carbine.new()
	return not stats.sprint_usable and not stats.jump_usable and not stats.reload_usable

func test_accuracy_changes_apply_immediately() -> bool:
	var stats = Carbine.new()
	stats.spread = 0.01
	stats.recoil = 0.08
	return is_equal_approx(stats.spread, 0.01) and is_equal_approx(stats.recoil, 0.08)

func test_responsiveness_changes_apply_immediately() -> bool:
	var stats = Carbine.new()
	stats.fire_rate = 10.0
	stats.reload_time = 1.5
	return is_equal_approx(stats.fire_rate, 10.0) and is_equal_approx(stats.reload_time, 1.5)

func test_tuning_changes_are_instance_local() -> bool:
	var changed = Carbine.new()
	var untouched = Carbine.new()
	changed.spread = 0.0
	changed.recoil = 0.0
	changed.fire_rate = 12.0
	changed.reload_time = 1.0
	return (
		is_equal_approx(untouched.spread, 0.015)
		and is_equal_approx(untouched.recoil, 0.12)
		and is_equal_approx(untouched.fire_rate, 8.0)
		and is_equal_approx(untouched.reload_time, 2.1)
	)
