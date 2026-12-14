extends SceneTree
## Headless self test for scripts/game/mode_tdm.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_mode_tdm.gd (exits 0 on pass).

const ModeTdm = preload("res://scripts/game/mode_tdm.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _fighter(team: String) -> Node:
	var n := Node.new()
	n.set_meta("team", team)
	root.add_child(n)
	return n


func _initialize() -> void:
	var events := _EventBus.new()
	events.add_to_group("game_events")
	root.add_child(events)

	var m: ModeTdm = ModeTdm.new()
	m.score_limit = 3
	m.time_limit = 10.0
	m.use_internal_clock = false
	root.add_child(m)
	await process_frame
	check(m.is_in_group("game_mode"), "joins group game_mode")

	var red := _fighter("red")
	var red2 := _fighter("red")
	var blue := _fighter("blue")
	check(m.register_kill(red, blue) == "", "kills ignored before start")

	var score_events: Array = []
	m.score_changed.connect(func(t: String, s: int, _all: Dictionary) -> void: score_events.append([t, s]))
	var won: Array = []
	m.match_won.connect(func(t: String) -> void: won.append(t))
	var ended: Array = []
	m.match_ended.connect(func(w: String, _s: Dictionary) -> void: ended.append(w))
	var draws := [0]
	m.match_draw.connect(func() -> void: draws[0] += 1)

	m.start_match()
	check(m.running and m.time_left == 10.0, "match running with full time")
	check(score_events.size() == 2, "start emits score_changed for both teams")

	check(m.register_kill(red, blue) == "red", "enemy kill scores for killer team")
	check(m.scores["red"] == 1, "red has 1")
	check(m.register_kill(red, red2) == "", "teamkill with no penalty changes nothing")
	m.teamkill_penalty = 1
	check(m.register_kill(blue, blue) == "", "suicide at 0 cannot go below zero")
	check(m.scores["blue"] == 0, "blue stays 0")
	check(m.register_kill(red, red2) == "red", "teamkill penalises red")
	check(m.scores["red"] == 0, "red back to 0")
	check(m.register_kill(null, blue) == "", "environment kill at 0 changes nothing")

	# Kills through game_events.
	events.kill.emit(red, blue)
	events.player_killed.emit(red, blue, true)
	check(m.scores["red"] == 2, "game_events kill signals score, got %d" % m.scores["red"])
	check(m.leading_team() == "red", "red leads")

	# Score limit win.
	events.kill.emit(red, blue)
	check(m.ended and m.winner == "red", "red wins at score limit")
	check(won == ["red"] and ended == ["red"], "match_won and match_ended fire once")
	events.kill.emit(blue, red)
	check(m.scores["blue"] == 0, "no scoring after the match ends")

	# Time up draw through an outside clock.
	m.start_match()
	m.register_kill(red, blue)
	m.register_kill(blue, red)
	var ticks: Array = []
	m.time_left_changed.connect(func(s: float) -> void: ticks.append(s))
	m.set_time_left(5.0)
	m.set_time_left(4.6)
	m.set_time_left(4.2)
	check(ticks.size() == 1, "time_left_changed once per whole second, got %d" % ticks.size())
	events.match_time_up.emit()
	check(m.ended and m.winner == "", "equal scores at time up is a draw")
	check(draws[0] == 1, "match_draw emitted")
	check(ended.back() == "", "match_ended with empty winner on draw")

	# Internal clock decides on time.
	m.use_internal_clock = true
	m.time_limit = 1.0
	m.start_match()
	m.register_kill(blue, red)
	for i in 30:
		m.advance(0.05)
	check(m.ended and m.winner == "blue", "internal clock time up gives the leader the win")

	# A game_events node added later is picked up.
	var late := _LateBus.new()
	root.add_child(late)
	await process_frame
	m.time_limit = 30.0
	m.start_match()
	late.match_time_up.emit()
	check(m.ended and m.winner == "", "late game_events node connected")

	# No time limit: advance does nothing.
	m.time_limit = 0.0
	m.start_match()
	m.advance(1000.0)
	check(m.running and not m.ended, "no time limit means no time out")
	m.add_score("green", 5)
	check(not m.scores.has("green"), "unknown team ignored")

	if failures == 0:
		print("TEST OK mode_tdm")
		quit(0)
	else:
		print("TEST FAIL mode_tdm: %d" % failures)
		quit(1)


class _EventBus:
	extends Node
	signal kill(killer: Node, victim: Node)
	signal player_killed(killer: Node, victim: Node, headshot: bool)
	signal match_time_up()


class _LateBus:
	extends Node
	signal match_time_up()

	func _ready() -> void:
		add_to_group("game_events")
