extends SceneTree
## Escalated jobs G964 to G967: damage indicator tuner, playtest route planner, bot pathfinding tuner, player damage
## indicator. Headless.

const Indicator = preload("res://scripts/visuals/player_damage_indicator.gd")
const IndTuner = preload("res://scripts/damage/damage_indicator_tuner.gd")
const Planner = preload("res://scripts/bot/playtest_bot_route_planner.gd")
const PathTuner = preload("res://scripts/bot/bot_pathfinding_tuner.gd")

var failures := 0


func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + label)


class Bot extends Node:
	var move_speed := 0.0
	var avoidance_radius := 0.0
	var path_smoothing := 0.0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# G967 indicator: same type adds up, types get their own rows, rows fade out.
	var ind: CanvasLayer = Indicator.new()
	root.add_child(ind)
	await process_frame
	ind.show_damage(20.0, "bullet")
	ind.show_damage(15.0, "bullet")
	ind.show_damage(40.0, "explosive")
	check(ind.total_for("bullet") == 35.0, "bullet hits add up")
	check(ind.get_child_count() == 2, "one row per type")
	ind.show_damage(0.0, "fall")
	check(ind.total_for("fall") == 0.0, "zero damage ignored")
	# G964 tuner pushes size and duration to indicators.
	var tun: Node = IndTuner.new()
	root.add_child(tun)
	await process_frame
	tun.set_size(500)
	check(tun.size == tun.max_size and ind.font_size == tun.max_size, "size clamped and pushed")
	tun.set_duration(0.2)
	check(is_equal_approx(ind.display_duration, 0.2), "duration pushed")
	ind._process(2.0)
	check(ind.get_child_count() == 0 or ind.total_for("bullet") == 0.0, "rows expire")
	# G965 planner.
	var pl: Node = Planner.new()
	root.add_child(pl)
	await process_frame
	var pts := PackedVector3Array([Vector3.ZERO, Vector3(5, 0, 0), Vector3(5, 0, 5)])
	pl.set_route("patrol", pts)
	var seq: Array = []
	for i in 5:
		seq.append(pl.advance())
	check(seq == [1, 2, 1, 0, 1], "patrol goes back and forth: " + str(seq))
	pl.set_route("sweep", pts)
	pl.advance()
	pl.advance()
	check(pl.advance() == -1 and pl.is_finished(), "sweep finishes")
	pl.set_route("loop", pts)
	check(pl.reached(Vector3(0.5, 3, 0)), "reach ignores height")
	pl.update(Vector3(0.2, 0, 0))
	check(pl.index == 1, "update advances at the point")
	# G966 tuner with type overrides.
	var pt: Node = PathTuner.new()
	root.add_child(pt)
	var bot := Bot.new()
	bot.add_to_group("bot_pathfinding")
	bot.add_to_group("bot_type_scout")
	root.add_child(bot)
	await process_frame
	pt.set_override("scout", "move_speed", 7.5)
	check(bot.move_speed == 7.5 and bot.avoidance_radius == pt.avoidance_radius, "scout override pushed")
	check(pt.settings_for("")["move_speed"] == pt.move_speed, "base settings untouched")
	for n in [ind, tun, pl, pt, bot]:
		n.queue_free()
	await process_frame
	print("PASS test_g964_g967" if failures == 0 else "FAIL test_g964_g967 (%d)" % failures)
	quit(0 if failures == 0 else 1)
