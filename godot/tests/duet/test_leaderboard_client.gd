extends SceneTree
## Headless self test for scripts/online/leaderboard_client.gd. Uses mock mode, canned replies and a closed
## local port, so it never talks to the internet.
## Run: godot --headless --path godot -s res://tests/duet/test_leaderboard_client.gd (exits 0 on pass).

const LeaderboardClient = preload("res://scripts/online/leaderboard_client.gd")

var failures := 0
var submitted: Dictionary = {}
var tops: Dictionary = {}
var fails: Dictionary = {}


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	var lc: LeaderboardClient = LeaderboardClient.new()
	root.add_child(lc)
	await process_frame
	lc.run_submitted.connect(func(id: int, r: Dictionary) -> void: submitted[id] = r)
	lc.top_fetched.connect(func(id: int, _m: String, e: Array) -> void: tops[id] = e)
	lc.request_failed.connect(func(id: int, k: String, _msg: String) -> void: fails[id] = k)
	check(lc.mock_mode, "mock mode is on by default")
	check(lc.base_url == "https://api.kinetic.erod.dev", "default base url")

	# Mock submissions and ranking.
	var a := lc.submit_run({"player_name": "Vex", "map_id": "range", "time_ms": 42000, "team": "red"})
	var b := lc.submit_run({"player_name": "Nyx", "map_id": "range", "time_ms": 38000, "team": "blue"})
	var c := lc.submit_run({"player_name": "Vex", "map_id": "range", "time_ms": 45000})
	var d := lc.submit_run({"player_name": "Vex", "map_id": "range", "time_ms": 30000.0})
	var other := lc.submit_run({"player_name": "Zed", "map_id": "hub", "time_ms": 1000})
	check(submitted.is_empty(), "mock answers are async")
	await process_frame
	check(submitted.has(a) and submitted[a]["rank"] == 1, "first run rank 1")
	check(submitted[b]["rank"] == 1, "faster run takes rank 1")
	check(submitted[c]["rank"] == 2 and submitted[c]["best_time_ms"] == 42000, "slower run keeps personal best")
	check(submitted[d]["rank"] == 1 and submitted[d]["best_time_ms"] == 30000, "new personal best ranks first")
	check(submitted[other]["rank"] == 1, "maps ranked separately")

	var t := lc.fetch_top("range", 10)
	var t1 := lc.fetch_top("range", 1)
	var t0 := lc.fetch_top("nowhere")
	await process_frame
	check(tops[t].size() == 2, "one row per player, got %d" % tops[t].size())
	check(tops[t][0]["player_name"] == "Vex" and tops[t][0]["time_ms"] == 30000, "fastest first")
	check(tops[t1].size() == 1, "limit respected")
	check(tops[t0].is_empty(), "unknown map is empty")

	# Invalid input fails cleanly and asynchronously.
	var bad1 := lc.submit_run({"map_id": "range", "time_ms": 1})
	var bad2 := lc.submit_run({"player_name": "x", "map_id": "range", "time_ms": -5})
	var bad3 := lc.submit_run({"player_name": "x", "map_id": "", "time_ms": 5})
	var bad4 := lc.fetch_top("  ")
	check(fails.is_empty(), "failures are async")
	await process_frame
	for id in [bad1, bad2, bad3, bad4]:
		check(fails.get(id) == "invalid", "invalid request %d reported" % id)
		check(not submitted.has(id) and not tops.has(id), "no success signal for %d" % id)

	# Canned server replies.
	lc.handle_response(100, "submit", "", HTTPRequest.RESULT_SUCCESS, 200, '{"rank": 3, "best_time_ms": 1}'.to_utf8_buffer())
	check(submitted.has(100) and submitted[100]["rank"] == 3, "submit reply parsed")
	lc.handle_response(101, "top", "range", HTTPRequest.RESULT_SUCCESS, 200, '{"entries": [{"rank": 1}, 5]}'.to_utf8_buffer())
	check(tops.has(101) and tops[101].size() == 1, "top reply parsed, junk rows dropped")
	lc.handle_response(102, "top", "range", HTTPRequest.RESULT_SUCCESS, 503, PackedByteArray())
	check(fails.get(102) == "http", "http error")
	lc.handle_response(103, "top", "range", HTTPRequest.RESULT_SUCCESS, 200, "<html>".to_utf8_buffer())
	check(fails.get(103) == "parse", "bad json")
	lc.handle_response(104, "top", "range", HTTPRequest.RESULT_SUCCESS, 200, '{"oops": 1}'.to_utf8_buffer())
	check(fails.get(104) == "parse", "missing entries")
	lc.handle_response(105, "submit", "", HTTPRequest.RESULT_TIMEOUT, 0, PackedByteArray())
	check(fails.get(105) == "timeout", "timeout")
	lc.handle_response(106, "submit", "", HTTPRequest.RESULT_CANT_CONNECT, 0, PackedByteArray())
	check(fails.get(106) == "network", "network failure")

	# Real HTTPRequest against a closed local port fails cleanly.
	lc.mock_mode = false
	lc.base_url = "http://127.0.0.1:9"
	lc.timeout_seconds = 3.0
	var live := lc.fetch_top("range")
	check(lc.pending_count() == 1, "request in flight")
	var waited := 0
	while not fails.has(live) and waited < 600:
		await process_frame
		waited += 1
	check(fails.has(live) and (fails[live] == "network" or fails[live] == "timeout"), "unreachable server fails cleanly, got %s" % str(fails.get(live)))
	check(lc.pending_count() == 0, "nothing left in flight")

	# Busy limit and cancel.
	lc.max_in_flight = 1
	var r1 := lc.fetch_top("range")
	var r2 := lc.fetch_top("range")
	await process_frame
	check(fails.get(r2) == "busy", "second request refused while busy")
	lc.cancel_all()
	check(fails.get(r1) == "network" and lc.pending_count() == 0, "cancel_all fails pending requests")

	if failures == 0:
		print("TEST OK leaderboard_client")
		quit(0)
	else:
		print("TEST FAIL leaderboard_client: %d" % failures)
		quit(1)
