extends SceneTree
## Headless self test for scripts/game/team_manager.gd.
## Run: godot --headless --path godot -s res://tests/duet/test_team_manager.gd (exits 0 on pass).

const TeamManager = preload("res://scripts/game/team_manager.gd")

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	var tm: TeamManager = TeamManager.new()
	root.add_child(tm)
	check(tm.is_in_group("team_manager"), "joins group team_manager")
	check(TeamManager.COLOR_RED == Color("#ff2a3a"), "red color")
	check(TeamManager.COLOR_BLUE == Color("#2a7bff"), "blue color")
	check(TeamManager.color_for("blue") == TeamManager.COLOR_BLUE, "color_for blue")
	check(TeamManager.other_team("red") == "blue", "other_team")
	check(TeamManager.other_team("green") == "", "other_team invalid")

	var changes: Array = []
	tm.team_changed.connect(func(m: Node, o: String, n: String) -> void: changes.append([m, o, n]))
	var rebalances: Array = []
	tm.teams_rebalanced.connect(func(moved: Array) -> void: rebalances.append(moved))

	var player := CharacterBody3D.new()
	player.add_to_group("player")
	root.add_child(player)
	check(tm.assign(player) == "red", "first auto assign is red")
	check(player.get_meta("team") == "red", "meta team set")
	check(player.is_in_group("team_red"), "group team_red")
	check(changes.size() == 1 and changes[0][1] == "" and changes[0][2] == "red", "team_changed on assign")

	var bots: Array[Node] = []
	for i in 5:
		var b := Node3D.new()
		root.add_child(b)
		bots.append(b)
		tm.assign(b)
	check(tm.count("red") == 3 and tm.count("blue") == 3, "auto assign alternates to balance")
	check(tm.assign(player, "red") == "red", "same team assign is a no-op")
	var red_count: int = tm.count("red")
	tm.assign(player, "red")
	tm.assign(bots[4])
	check(tm.team_of(bots[4]) == "blue" and tm.count("red") == red_count, "auto assign keeps an existing member's team")

	# Force imbalance: put three bots on red explicitly.
	tm.auto_balance = false
	for b in bots:
		tm.assign(b, "red")
	check(tm.count("red") == 6 and tm.count("blue") == 0, "explicit assignment can unbalance")
	check(not tm.is_balanced(), "unbalanced detected")
	var moved: Array[Node] = tm.rebalance()
	check(tm.is_balanced(), "balanced after rebalance")
	check(moved.size() == 3, "moved three members, got %d" % moved.size())
	check(not moved.has(player), "player protected from rebalance")
	check(rebalances.size() == 1, "teams_rebalanced emitted once")
	check(tm.rebalance().is_empty(), "rebalance on balanced teams moves nobody")
	check(rebalances.size() == 1, "no signal when nothing moved")

	# Switching and removal.
	var before := tm.team_of(bots[0])
	check(tm.switch_team(bots[0]) == TeamManager.other_team(before), "switch_team flips team")
	check(not bots[0].is_in_group("team_" + before), "old group removed on switch")
	var stranger := Node.new()
	check(tm.switch_team(stranger) == "", "switch unknown member returns empty")
	stranger.free()

	tm.auto_balance = true
	var red_before: int = tm.count("red")
	var blue_before: int = tm.count("blue")
	var victim: Node = tm.members_of("blue")[0] if blue_before >= red_before else tm.members_of("red")[0]
	victim.queue_free()
	await process_frame
	await process_frame
	check(tm.count("red") + tm.count("blue") == 5, "freed member forgotten")
	check(tm.is_balanced(), "still balanced after a member leaves")

	# Re-assign after remove must not error on the exit hook.
	var again := Node.new()
	root.add_child(again)
	tm.assign(again, "blue")
	tm.remove(again)
	check(tm.team_of(again) == "", "removed member has no team")
	check(not again.has_meta("team"), "meta cleared on remove")
	tm.assign(again, "red")
	check(tm.team_of(again) == "red", "re-assign after remove works")

	# Only the player left on a big team: protected player still moves as a last resort.
	tm.clear()
	tm.auto_balance = false
	var p2 := Node.new()
	p2.add_to_group("player")
	root.add_child(p2)
	var lone := Node.new()
	root.add_child(lone)
	tm.assign(p2, "red")
	tm.assign(lone, "blue")
	tm.max_imbalance = 1
	tm.assign(lone, "red")
	tm.rebalance()
	check(tm.team_of(p2) == "red", "player kept when another member can move")
	check(tm.assign(null) == "", "null member ignored")

	if failures == 0:
		print("TEST OK team_manager")
		quit(0)
	else:
		print("TEST FAIL team_manager: %d" % failures)
		quit(1)
