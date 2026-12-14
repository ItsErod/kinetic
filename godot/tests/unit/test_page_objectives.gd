extends RefCounted
## Unit test for rerouted job s00_M5106: scripts/tablet/page_objectives.gd. Synchronous, with fake match nodes.

const Page = preload("res://scripts/tablet/page_objectives.gd")


class FakeMode extends Node:
	var scores := {"red": 30, "blue": 10}
	var time_left := 95.0
	var running := true
	var ended := false

	func _init() -> void:
		add_to_group("game_mode")
		add_to_group("mode_tdm")


class FakeZone extends Node:
	var owner_team := "blue"
	var progress := 0.5

	func _init() -> void:
		add_to_group("capture_zone")
		set_meta("map_label", "Alpha roof")


class FakeChallenge extends Node:
	var started := 0

	func _init() -> void:
		add_to_group("range_challenge")

	func start_challenge() -> void:
		started += 1


func test_self_test() -> bool:
	return Page.self_test()


func test_reads_match_and_objectives() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var h := Node.new()
	tree.root.add_child(h)
	h.add_child(FakeMode.new())
	h.add_child(FakeZone.new())
	var ch := FakeChallenge.new()
	h.add_child(ch)
	var page: Control = Page.new()
	h.add_child(page)
	var ok: bool = (page.get("mode_label") as Label).text == "TEAM DEATHMATCH"
	ok = ok and (page.get("time_label") as Label).text == "1:35" and (page.get("phase_label") as Label).text == "LIVE"
	ok = ok and (page.get("score_label") as Label).text == "RED 30   BLUE 10"
	ok = ok and is_equal_approx((page.get("red_bar") as Control).size_flags_stretch_ratio, 0.75)
	ok = ok and (page.get("items") as Array).size() == 2
	ok = ok and page.call("handle_action", "accept") == true and ch.started == 1
	ok = ok and page.call("handle_action", "down") == true and int(page.get("selected")) == 1
	ok = ok and page.call("handle_action", "accept") == false
	tree.root.remove_child(h)
	h.free()
	return ok
