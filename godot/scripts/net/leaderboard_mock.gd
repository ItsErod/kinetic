extends Node
## KINETIC offline leaderboard server: answers the same routes as https://api.kinetic.erod.dev so
## leaderboard_client.gd works with no network, through its real response parsing.
## Wiring: add as a child of main (PARTS entry "res://scripts/net/leaderboard_mock.gd") or an autoload named
## LeaderboardMock. It joins group "leaderboard_mock". While leaderboard_client is in mock_mode and this node exists,
## the client sends every request here instead of keeping runs in its own memory.
##
## Routes (JSON in and out):
##   GET  /v1/health                          200 {"ok": true, "mock": true}
##   POST /v1/runs                            201 {"rank", "best_time_ms", "run_id", "mock": true}, 400 on a bad run
##   GET  /v1/leaderboards/<map_id>/top?limit=N   200 {"map_id", "entries": [{"rank", "player_name", "time_ms", "team"}]}
##   anything else                            404, a known path with the wrong method gives 405
## Test helpers: offline (every request fails to connect), fail_next(code, count) and latency_seconds.

signal request_served(method: String, path: String, code: int)

const MAX_NAME_LENGTH := 24
const MAX_LIMIT := 100
const DEFAULT_PATH := "user://leaderboard_mock.json"
const DEMO_RUNS := [
	{"player_name": "Kestrel-Six", "map_id": "hub_parkour", "time_ms": 41250, "team": "red"},
	{"player_name": "Bastion-Two", "map_id": "hub_parkour", "time_ms": 43980, "team": "blue"},
	{"player_name": "Rook", "map_id": "hub_parkour", "time_ms": 47310, "team": "blue"},
	{"player_name": "Vanta", "map_id": "range", "time_ms": 28400, "team": "red"},
	{"player_name": "Halcyon", "map_id": "range", "time_ms": 30125, "team": "blue"},
]

## Fill new boards with a few made up runs so the tablet has something to show.
@export var seed_demo_runs := true
## Save runs to path between sessions.
@export var persist := false
@export var path := DEFAULT_PATH
## Seconds before each answer (0 answers on the next frame).
@export var latency_seconds := 0.0
## Simulate no connection: every request fails with a connection error.
@export var offline := false

var runs: Array[Dictionary] = []
var _fail_queue: Array[int] = []
var _next_run := 1


func _init() -> void:
	add_to_group("leaderboard_mock")


func _ready() -> void:
	if persist and load_runs():
		return
	if seed_demo_runs:
		reset(true)


## Clears every run, optionally putting the demo runs back.
func reset(with_demo: bool = false) -> void:
	runs.clear()
	_next_run = 1
	if with_demo:
		for r in DEMO_RUNS:
			runs.append((r as Dictionary).duplicate())


## The next count requests answer with this HTTP code (for example 500 or 429).
func fail_next(code: int, count: int = 1) -> void:
	for i in count:
		_fail_queue.append(code)


## Answers one request synchronously: {"code": int, "body": String}.
func handle(method: String, request_path: String, body: String = "") -> Dictionary:
	method = method.to_upper()
	var reply := _route(method, request_path, body)
	request_served.emit(method, request_path, int(reply["code"]))
	return reply


## Answers a request for leaderboard_client later (next frame or after latency_seconds) by calling
## client.handle_response(id, kind, map_id, result, code, body), exactly like a finished HTTPRequest.
func serve(client: Object, id: int, kind: String, map_id: String, method: String, request_path: String, body: String) -> void:
	var result := HTTPRequest.RESULT_SUCCESS
	var reply := {"code": 0, "body": ""}
	if offline:
		result = HTTPRequest.RESULT_CANT_CONNECT
	else:
		reply = handle(method, request_path, body)
	if latency_seconds > 0.0 and is_inside_tree():
		await get_tree().create_timer(latency_seconds).timeout
	else:
		await _next_frame()
	if client != null and is_instance_valid(client) and client.has_method("handle_response"):
		client.call("handle_response", id, kind, map_id, result, int(reply["code"]), str(reply["body"]).to_utf8_buffer())


## Best run per player and map, fastest first, for one map.
func board(map_id: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for r in runs:
		if r["map_id"] == map_id:
			rows.append(r)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["time_ms"]) < int(b["time_ms"]))
	return rows


func save_runs() -> bool:
	_ensure_dir()
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version": 1, "runs": runs}))
	f.close()
	return true


func load_runs() -> bool:
	if not FileAccess.file_exists(path):
		return false
	var text := FileAccess.get_file_as_string(path)
	var data: Variant = _parse(text)
	if not (data is Dictionary) or not (data.get("runs") is Array):
		return false
	runs.clear()
	for r in data["runs"]:
		if r is Dictionary and _validate(r) == "":
			runs.append({"player_name": str(r["player_name"]), "map_id": str(r["map_id"]),
				"time_ms": int(r["time_ms"]), "team": str(r.get("team", ""))})
	return true


func _route(method: String, request_path: String, body: String) -> Dictionary:
	if not _fail_queue.is_empty():
		var code: int = _fail_queue.pop_front()
		return _json(code, {"error": "injected failure", "code": code})
	var parts := request_path.split("?", true, 1)
	var route := parts[0].trim_suffix("/")
	var query := parts[1] if parts.size() > 1 else ""
	if route == "/v1/health":
		return _json(200, {"ok": true, "mock": true}) if method == "GET" else _json(405, {"error": "method not allowed"})
	if route == "/v1/runs":
		return _submit(body) if method == "POST" else _json(405, {"error": "method not allowed"})
	if route.begins_with("/v1/leaderboards/") and route.ends_with("/top"):
		if method != "GET":
			return _json(405, {"error": "method not allowed"})
		var map_id := route.trim_prefix("/v1/leaderboards/").trim_suffix("/top").uri_decode()
		if map_id == "" or map_id.contains("/"):
			return _json(404, {"error": "not found"})
		return _top(map_id, _query_int(query, "limit", 10))
	return _json(404, {"error": "not found"})


func _submit(body: String) -> Dictionary:
	var data: Variant = _parse(body)
	if not (data is Dictionary):
		return _json(400, {"error": "body is not a JSON object"})
	var err := _validate(data)
	if err != "":
		return _json(400, {"error": err})
	var run := {
		"player_name": str(data["player_name"]).strip_edges().substr(0, MAX_NAME_LENGTH),
		"map_id": str(data["map_id"]).strip_edges(),
		"time_ms": int(data["time_ms"]),
		"team": str(data.get("team", "")),
	}
	var best := run["time_ms"] as int
	var kept := false
	for r in runs:
		if r["player_name"] == run["player_name"] and r["map_id"] == run["map_id"]:
			if best < int(r["time_ms"]):
				r["time_ms"] = best
				r["team"] = run["team"]
			best = int(r["time_ms"])
			kept = true
			break
	if not kept:
		runs.append(run)
	var rank := 1
	for r in runs:
		if r["map_id"] == run["map_id"] and int(r["time_ms"]) < best:
			rank += 1
	var run_id := "mock-%d" % _next_run
	_next_run += 1
	if persist:
		save_runs()
	return _json(201, {"rank": rank, "best_time_ms": best, "run_id": run_id, "mock": true})


func _top(map_id: String, limit: int) -> Dictionary:
	limit = clampi(limit, 1, MAX_LIMIT)
	var rows := board(map_id)
	var entries: Array = []
	for i in mini(limit, rows.size()):
		entries.append({"rank": i + 1, "player_name": rows[i]["player_name"], "time_ms": int(rows[i]["time_ms"]),
			"team": rows[i]["team"]})
	return _json(200, {"map_id": map_id, "entries": entries, "mock": true})


static func _validate(run: Dictionary) -> String:
	var n: Variant = run.get("player_name", "")
	if not (n is String) or (n as String).strip_edges() == "":
		return "player_name is missing"
	var m: Variant = run.get("map_id", "")
	if not (m is String) or (m as String).strip_edges() == "":
		return "map_id is missing"
	var t: Variant = run.get("time_ms", 0)
	if not (t is int or t is float) or float(t) <= 0.0:
		return "time_ms must be a positive number"
	return ""


static func _query_int(query: String, key: String, fallback: int) -> int:
	for pair in query.split("&", false):
		var kv := pair.split("=", true, 1)
		if kv.size() == 2 and kv[0] == key and kv[1].is_valid_int():
			return kv[1].to_int()
	return fallback


## Parses JSON without printing an engine error on bad input. Returns null when it is not JSON.
static func _parse(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	return json.data


static func _json(code: int, data: Dictionary) -> Dictionary:
	return {"code": code, "body": JSON.stringify(data)}


func _next_frame() -> void:
	if is_inside_tree():
		await get_tree().process_frame


func _ensure_dir() -> void:
	var dir := path.get_base_dir()
	if dir != "" and not DirAccess.dir_exists_absolute(dir):
		DirAccess.make_dir_recursive_absolute(dir)
