extends RefCounted
## Unit test for rerouted job s00_M5105: scripts/tablet/page_leaderboards.gd. Synchronous, with a fake client.

const Page = preload("res://scripts/tablet/page_leaderboards.gd")


class FakeClient extends Node:
	signal top_fetched(request_id: int, map_id: String, entries: Array)
	signal request_failed(request_id: int, kind: String, message: String)
	var mock_mode := true
	var last_map := ""
	var next := 40

	func _init() -> void:
		add_to_group("leaderboard_client")

	func fetch_top(map_id: String, _limit: int = 10) -> int:
		last_map = map_id
		next += 1
		return next


func test_self_test() -> bool:
	return Page.self_test()


func test_fills_from_client() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var h := Node.new()
	tree.root.add_child(h)
	var fc := FakeClient.new()
	h.add_child(fc)
	var page: Control = Page.new()
	h.add_child(page)
	var ok: bool = bool(page.get("loading")) and fc.last_map == "range"
	ok = ok and (page.get("info_label") as Label).text == "LOADING"
	var id := int(page.get("request_id"))
	fc.top_fetched.emit(id + 5, "range", [{"rank": 9}])
	ok = ok and (page.get("entries") as Array).is_empty()
	fc.top_fetched.emit(id, "range", [{"rank": 1, "player_name": "ETHAN", "time_ms": 12345, "team": "blue"},
			{"rank": 2, "player_name": "BOT", "time_ms": 15000, "team": "red"}])
	ok = ok and (page.get("entries") as Array).size() == 2 and (page.get("table") as Node).get_child_count() == 2
	ok = ok and str(page.get("status_label").text).contains("OFFLINE MOCK")
	page.call("handle_action", "right")
	fc.request_failed.emit(int(page.get("request_id")), "network", "down")
	ok = ok and bool(page.get("offline")) and (page.get("info_label") as Label).text.begins_with("OFFLINE")
	ok = ok and fc.last_map == "parkour"
	tree.root.remove_child(h)
	h.free()
	return ok
