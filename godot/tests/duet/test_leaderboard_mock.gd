extends SceneTree
## Headless self test for scripts/net/leaderboard_mock.gd and its hookup in scripts/online/leaderboard_client.gd.
## Uses user://duet_test_lb_mock.json, removed at the end.
## Run: godot --headless --path godot -s res://tests/duet/test_leaderboard_mock.gd (exits 0 on pass).

const Mock = preload("res://scripts/net/leaderboard_mock.gd")
const Client = preload("res://scripts/online/leaderboard_client.gd")
const TEST_PATH := "user://duet_test_lb_mock.json"

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	_run()


func _body(reply: Dictionary) -> Dictionary:
	var d: Variant = JSON.parse_string(str(reply["body"]))
	return d if d is Dictionary else {}


func _cleanup() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func _run() -> void:
	await process_frame
	_cleanup()
	var mock: Mock = Mock.new()
	root.add_child(mock)
	check(mock.is_in_group("leaderboard_mock"), "joins group leaderboard_mock")
	check(mock.board("hub_parkour").size() == 3, "demo runs seeded")

	# Direct routes.
	check(int(mock.handle("GET", "/v1/health")["code"]) == 200, "health")
	check(int(mock.handle("POST", "/v1/health")["code"]) == 405, "health wrong method")
	check(int(mock.handle("GET", "/v1/nope")["code"]) == 404, "unknown route")
	check(int(mock.handle("POST", "/v1/runs", "not json")["code"]) == 400, "bad json")
	check(int(mock.handle("POST", "/v1/runs", JSON.stringify({"player_name": "A", "map_id": "m", "time_ms": -5}))["code"]) == 400, "negative time")
	var r := mock.handle("POST", "/v1/runs", JSON.stringify({"player_name": "Vex", "map_id": "hub_parkour", "time_ms": 42000, "team": "red"}))
	check(int(r["code"]) == 201 and int(_body(r)["rank"]) == 2, "submit ranks second, got %s" % str(r))
	r = mock.handle("POST", "/v1/runs", JSON.stringify({"player_name": "Vex", "map_id": "hub_parkour", "time_ms": 50000}))
	check(int(_body(r)["best_time_ms"]) == 42000, "slower run keeps the best")
	check(mock.board("hub_parkour").size() == 4, "one row per player")
	r = mock.handle("GET", "/v1/leaderboards/hub_parkour/top?limit=2")
	var entries: Array = _body(r)["entries"]
	check(int(r["code"]) == 200 and entries.size() == 2, "top with limit")
	check(entries[0]["player_name"] == "Kestrel-Six" and int(entries[1]["time_ms"]) == 42000, "top order")
	check(int(mock.handle("GET", "/v1/leaderboards/empty_map/top")["code"]) == 200, "empty map still 200")
	check(int(mock.handle("POST", "/v1/leaderboards/x/top")["code"]) == 405, "top wrong method")
	mock.fail_next(500, 2)
	check(int(mock.handle("GET", "/v1/health")["code"]) == 500, "injected failure 1")
	check(int(mock.handle("GET", "/v1/health")["code"]) == 500, "injected failure 2")
	check(int(mock.handle("GET", "/v1/health")["code"]) == 200, "back to normal")

	# Through the client.
	var client: Client = Client.new()
	root.add_child(client)
	var got: Array = []
	client.run_submitted.connect(func(id: int, res: Dictionary) -> void: got.append(["submit", id, res]))
	client.top_fetched.connect(func(id: int, map_id: String, e: Array) -> void: got.append(["top", id, map_id, e]))
	client.request_failed.connect(func(id: int, kind: String, msg: String) -> void: got.append(["fail", id, kind]))
	var sid := client.submit_run({"player_name": "Nyx", "map_id": "range", "time_ms": 29000, "team": "blue"})
	check(got.is_empty(), "answers later, not inside the call")
	await process_frame
	await process_frame
	check(got.size() == 1 and got[0][0] == "submit" and got[0][1] == sid, "client got the mock answer, got %s" % str(got))
	check(got.size() == 1 and int(got[0][2].get("rank", 0)) == 2, "ranked against the demo runs")
	check(mock.board("range").size() == 3, "run stored in the mock, not the client")
	got.clear()
	var tid := client.fetch_top("range", 5)
	await process_frame
	await process_frame
	check(got.size() == 1 and got[0][0] == "top" and got[0][1] == tid and (got[0][3] as Array).size() == 3, "top through client")
	got.clear()
	mock.fail_next(503)
	client.fetch_top("range")
	await process_frame
	await process_frame
	check(got.size() == 1 and got[0][0] == "fail" and got[0][2] == "http", "http failure reaches request_failed")
	got.clear()
	mock.offline = true
	client.fetch_top("range")
	await process_frame
	await process_frame
	check(got.size() == 1 and got[0][2] == "network", "offline gives a network failure")
	mock.offline = false

	# Without the mock node the client falls back to its own memory.
	mock.queue_free()
	await process_frame
	got.clear()
	client.submit_run({"player_name": "Solo", "map_id": "range", "time_ms": 1000})
	await process_frame
	check(got.size() == 1 and got[0][0] == "submit" and int(got[0][2]["rank"]) == 1, "in-memory fallback still works")

	# Persistence.
	var p1: Mock = Mock.new()
	p1.persist = true
	p1.path = TEST_PATH
	root.add_child(p1)
	p1.handle("POST", "/v1/runs", JSON.stringify({"player_name": "Keep", "map_id": "range", "time_ms": 1234}))
	p1.queue_free()
	var p2: Mock = Mock.new()
	p2.persist = true
	p2.path = TEST_PATH
	root.add_child(p2)
	var kept := false
	for row in p2.board("range"):
		kept = kept or (row["player_name"] == "Keep" and int(row["time_ms"]) == 1234)
	check(kept, "runs persist between sessions")

	p2.queue_free()
	client.queue_free()
	_cleanup()
	if failures == 0:
		print("TEST OK test_leaderboard_mock")
	quit(0 if failures == 0 else 1)
