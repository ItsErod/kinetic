extends SceneTree
## Headless self test for scripts/save/stats_tracker.gd. Uses a stand-in profile store, no files written.
## Run: godot --headless --path godot -s res://tests/duet/test_stats_tracker.gd (exits 0 on pass).

const StatsTracker = preload("res://scripts/save/stats_tracker.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	var store := _FakeStore.new()
	store.add_to_group("profile_store")
	store.sections["stats"] = {"kills": 10, "deaths": 4, "wallrun_distance": 12.5, "shots_fired": 100, "shots_hit": 40}
	root.add_child(store)
	var bus := _Bus.new()
	bus.add_to_group("game_events")
	root.add_child(bus)
	var player := CharacterBody3D.new()
	player.add_to_group("player")
	root.add_child(player)
	var enemy := Node3D.new()
	root.add_child(enemy)
	await process_frame

	var st: StatsTracker = StatsTracker.new()
	root.add_child(st)
	await process_frame
	check(st.is_in_group("stats_tracker"), "joins group stats_tracker")
	check(st.get_stat("kills", true) == 10.0, "lifetime loaded from profile store")
	check(is_equal_approx(st.get_stat("wallrun_distance", true), 12.5), "float stat loaded")
	check(is_equal_approx(st.accuracy(true), 0.4), "lifetime accuracy")

	var finalized: Array = []
	st.match_stats_finalized.connect(func(m: Dictionary) -> void: finalized.append(m))

	bus.match_started.emit()
	check(st.in_match, "match_started begins a match")
	for i in 10:
		bus.weapon_fired.emit(player)
	bus.weapon_fired.emit(enemy)
	for i in 4:
		bus.shot_hit.emit(player, enemy, false)
	bus.shot_hit.emit(enemy, player, false)
	bus.kill.emit(player, enemy, true)
	bus.player_killed.emit(player, enemy, false)
	bus.kill.emit(enemy, player, false)
	bus.kill.emit(null, player)
	bus.kill.emit(enemy, enemy)
	bus.wall_run_ended.emit(player, 7.25)
	bus.wall_run_ended.emit(player, -3.0)
	bus.wall_run_ended.emit(enemy, 50.0)
	bus.slide_started.emit(player)
	bus.slide_started.emit(null)
	bus.mantled.emit(player)

	check(st.get_stat("shots_fired") == 10.0, "shots fired counts only the player")
	check(st.get_stat("shots_hit") == 4.0, "hits counted")
	check(is_equal_approx(st.accuracy(), 0.4), "match accuracy 40 percent")
	check(st.get_stat("kills") == 2.0, "kills from both kill signals")
	check(st.get_stat("headshots") == 1.0, "headshot counted")
	check(st.get_stat("deaths") == 2.0, "deaths incl. environment kill")
	check(is_equal_approx(st.get_stat("wallrun_distance"), 7.25), "wall run meters, negative and enemy ignored")
	check(st.get_stat("slides") == 2.0, "slides incl. actorless event")
	check(st.get_stat("mantles") == 1.0, "mantles")
	check(st.get_stat("kills", true) == 12.0, "lifetime grows with match")

	bus.match_ended.emit("red")
	check(not st.in_match, "match ended")
	check(finalized.size() == 1 and is_equal_approx(finalized[0]["accuracy"], 0.4), "finalized summary with accuracy")
	check(st.get_stat("matches_played", true) == 1.0, "matches played counted")
	check(store.saves == 1, "saved through profile store on match end")
	check(int(store.sections["stats"]["kills"]) == 12, "saved lifetime kills")
	bus.match_ended.emit()
	check(store.saves == 1, "second match_ended without a match does nothing")

	# A game_events node added later is picked up, including one that joins the group in _ready.
	var late := _LateBus.new()
	root.add_child(late)
	await process_frame
	late.slide_started.emit(player)
	check(st.get_stat("slides", true) == 3.0, "late game_events node connected")

	# Without a profile store everything still works.
	store.free()
	check(not st.save_to_profile(), "save without profile store returns false")
	check(StatsTracker.kd_of({"kills": 5, "deaths": 0}) == 5.0, "kd with no deaths")
	check(StatsTracker.accuracy_of({}) == 0.0, "accuracy with no shots")
	st.add("not_a_stat", 3)
	check(not st.lifetime.has("not_a_stat"), "unknown stat ignored")

	if failures == 0:
		print("TEST OK stats_tracker")
		quit(0)
	else:
		print("TEST FAIL stats_tracker: %d" % failures)
		quit(1)


class _Bus:
	extends Node
	signal kill(killer: Node, victim: Node, headshot: bool)
	signal player_killed(killer: Node, victim: Node, headshot: bool)
	signal weapon_fired(shooter: Node)
	signal shot_hit(shooter: Node, target: Node, headshot: bool)
	signal wall_run_ended(runner: Node, meters: float)
	signal slide_started(runner: Node)
	signal mantled(runner: Node)
	signal match_started()
	signal match_ended(winner: String)


class _LateBus:
	extends Node
	signal slide_started(runner: Node)

	func _ready() -> void:
		add_to_group("game_events")


class _FakeStore:
	extends Node
	var sections := {}
	var saves := 0

	func get_section(key: String) -> Dictionary:
		return sections.get(key, {})

	func set_section(key: String, value: Dictionary) -> void:
		sections[key] = value.duplicate()

	func save_profile() -> bool:
		saves += 1
		return true
