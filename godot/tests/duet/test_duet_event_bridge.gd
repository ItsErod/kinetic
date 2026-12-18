extends SceneTree
## Headless self test for scripts/game/duet_event_bridge.gd (range_bot.gd and stats_tracker.gd as real neighbours,
## a stand-in node with the health_component.gd signal shape).
## Run: godot --headless --path godot -s res://tests/duet/test_duet_event_bridge.gd (exits 0 on pass).

const Bridge = preload("res://scripts/game/duet_event_bridge.gd")
const RangeBot = preload("res://scripts/ai/range_bot.gd")
const StatsTracker = preload("res://scripts/save/stats_tracker.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _health_like() -> Node:
	var h := Node.new()
	h.add_user_signal("damaged", [{"name": "amount", "type": TYPE_FLOAT}, {"name": "source", "type": TYPE_OBJECT},
		{"name": "hit_pos", "type": TYPE_VECTOR3}, {"name": "headshot", "type": TYPE_BOOL}])
	h.add_user_signal("died", [{"name": "source", "type": TYPE_OBJECT}])
	return h


func _run() -> void:
	await process_frame
	var early_bot: RangeBot = RangeBot.new()
	root.add_child(early_bot)
	var bridge: Bridge = Bridge.new()
	root.add_child(bridge)
	check(bridge.is_in_group("game_events") and bridge.is_in_group("duet_event_bridge"), "groups")
	check(bridge.watched_count() == 1, "existing bot watched")

	var tracker: StatsTracker = StatsTracker.new()
	tracker.save_on_match_end = false
	root.add_child(tracker)
	await process_frame

	var hits: Array = []
	var kills: Array = []
	bridge.shot_hit.connect(func(s: Node, t: Node, h: bool) -> void: hits.append([s, t, h]))
	bridge.kill.connect(func(k: Node, v: Node, h: bool) -> void: kills.append([k, v, h]))

	# A bot added later is picked up.
	var bot: RangeBot = RangeBot.new()
	root.add_child(bot)
	await process_frame
	check(bridge.watched_count() == 2, "late bot watched")
	bot.take_damage(30.0, Vector3.ZERO, false)
	check(hits.size() == 1 and hits[0][0] == null and hits[0][1] == bot and not hits[0][2], "shot_hit from bot damage")
	bot.take_damage(200.0, Vector3.ZERO, true)
	check(kills.size() == 1 and kills[0][1] == bot and kills[0][2], "kill with headshot from bot death")
	check(int(tracker.get_stat("kills", true)) == 1, "stats_tracker counted the kill, got %s" % tracker.get_stat("kills", true))
	check(int(tracker.get_stat("headshots", true)) >= 1, "stats_tracker counted the headshot")

	# health_component shape on a damageable parent.
	var shooter := Node3D.new()
	root.add_child(shooter)
	var dummy := Node3D.new()
	dummy.add_to_group("damageable")
	var hc := _health_like()
	dummy.add_child(hc)
	root.add_child(dummy)
	await process_frame
	check(bridge.watched_count() == 3, "health component watched")
	hc.emit_signal("damaged", 10.0, shooter, Vector3.ZERO, true)
	check(hits.size() == 3 and hits[2][0] == shooter and hits[2][1] == dummy and hits[2][2], "shot_hit from health component")
	hc.emit_signal("died", null)
	check(kills.size() == 2 and kills[1][0] == shooter and kills[1][1] == dummy and kills[1][2], "kill fills killer and headshot from the last hit")

	# Unknown shapes are ignored, and switches work.
	var odd := Node.new()
	odd.add_user_signal("damaged")
	check(not bridge.watch(odd), "unknown signal shape ignored")
	odd.free()
	bridge.emit_shot_hit = false
	early_bot.take_damage(5.0)
	check(hits.size() == 3, "emit_shot_hit off")

	bot.queue_free()
	await process_frame
	check(bridge.watched_count() == 2, "freed bot forgotten")

	for n in [bridge, tracker, early_bot, shooter, dummy]:
		n.queue_free()
	if failures == 0:
		print("TEST OK test_duet_event_bridge")
	quit(0 if failures == 0 else 1)
