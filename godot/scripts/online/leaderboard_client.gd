extends Node
## KINETIC leaderboard client for the future API at https://api.kinetic.erod.dev.
## Wiring: autoload named LeaderboardClient (or a child of main). It joins group "leaderboard_client".
## Offline mock mode is on by default: runs are kept in memory and answered on the next frame, so the game
## behaves the same with or without a server. Turn mock_mode off once the API is live. No keys or tokens.
## When a scripts/net/leaderboard_mock.gd node (group "leaderboard_mock") exists, mock mode sends requests to it.
##
## Every call returns a request id and answers later with exactly one signal:
## run_submitted or top_fetched on success, request_failed on any failure (never both, never an exception).
## Failure kinds: "invalid" (bad input), "busy" (too many requests in flight), "network", "timeout",
## "http" (non 2xx status), "parse" (response was not the expected JSON).
##
## Assumed API (adjust the paths when the server exists):
##   POST {base_url}/v1/runs                      body {player_name, map_id, time_ms, team, client}
##     -> {"rank": int, "best_time_ms": int, "run_id": String}
##   GET  {base_url}/v1/leaderboards/{map_id}/top?limit=N
##     -> {"entries": [{"rank": int, "player_name": String, "time_ms": int, "team": String}]}

signal run_submitted(request_id: int, result: Dictionary)
signal top_fetched(request_id: int, map_id: String, entries: Array)
signal request_failed(request_id: int, kind: String, message: String)

const DEFAULT_BASE_URL := "https://api.kinetic.erod.dev"
const MAX_NAME_LENGTH := 24
const MAX_LIMIT := 100
const CLIENT_TAG := "kinetic-godot"

@export var mock_mode := true
@export var base_url := DEFAULT_BASE_URL
@export var timeout_seconds := 8.0
@export var max_in_flight := 4

var _next_id := 1
var _in_flight: Dictionary = {}   # request id -> HTTPRequest
var _mock_runs: Array[Dictionary] = []


func _init() -> void:
	add_to_group("leaderboard_client")


## Submits a finished run. run needs "player_name", "map_id" and a positive "time_ms"; "team" is optional.
func submit_run(run: Dictionary) -> int:
	var id := _take_id()
	var err := validate_run(run)
	if err != "":
		_fail_later(id, "invalid", err)
		return id
	var body := {
		"player_name": str(run["player_name"]).strip_edges().substr(0, MAX_NAME_LENGTH),
		"map_id": str(run["map_id"]),
		"time_ms": int(run["time_ms"]),
		"team": str(run.get("team", "")),
		"client": CLIENT_TAG,
	}
	if mock_mode:
		var server := _mock_server()
		if server != null:
			server.call("serve", self, id, "submit", "", "POST", "/v1/runs", JSON.stringify(body))
		else:
			_mock_submit.call_deferred(id, body)
		return id
	_send(id, "submit", "/v1/runs", HTTPClient.METHOD_POST, JSON.stringify(body), "")
	return id


## Fetches the best runs for a map, fastest first.
func fetch_top(map_id: String, limit: int = 10) -> int:
	var id := _take_id()
	if map_id.strip_edges() == "":
		_fail_later(id, "invalid", "map_id is empty")
		return id
	limit = clampi(limit, 1, MAX_LIMIT)
	var path := "/v1/leaderboards/%s/top?limit=%d" % [map_id.uri_encode(), limit]
	if mock_mode:
		var server := _mock_server()
		if server != null:
			server.call("serve", self, id, "top", map_id, "GET", path, "")
		else:
			_mock_top.call_deferred(id, map_id, limit)
		return id
	_send(id, "top", path, HTTPClient.METHOD_GET, "", map_id)
	return id


func pending_count() -> int:
	return _in_flight.size()


## Stops every request in flight. Each one reports request_failed with kind "network".
func cancel_all() -> void:
	for id in _in_flight.keys():
		var req: HTTPRequest = _in_flight[id]
		_in_flight.erase(id)
		if is_instance_valid(req):
			req.cancel_request()
			req.queue_free()
		request_failed.emit(id, "network", "cancelled")


static func validate_run(run: Dictionary) -> String:
	var name_v: Variant = run.get("player_name", "")
	if not (name_v is String) or (name_v as String).strip_edges() == "":
		return "player_name is missing"
	var map_v: Variant = run.get("map_id", "")
	if not (map_v is String) or (map_v as String).strip_edges() == "":
		return "map_id is missing"
	var t: Variant = run.get("time_ms", 0)
	if not (t is int or t is float) or float(t) <= 0.0:
		return "time_ms must be a positive number"
	return ""


func clear_mock() -> void:
	_mock_runs.clear()


## The offline server (scripts/net/leaderboard_mock.gd, group "leaderboard_mock") when one is running.
func _mock_server() -> Node:
	if not is_inside_tree():
		return null
	var n := get_tree().get_first_node_in_group("leaderboard_mock")
	return n if n != null and n.has_method("serve") else null


func _take_id() -> int:
	var id := _next_id
	_next_id += 1
	return id


func _fail_later(id: int, kind: String, message: String) -> void:
	request_failed.emit.call_deferred(id, kind, message)


func _send(id: int, kind: String, path: String, method: int, body: String, map_id: String) -> void:
	if not is_inside_tree():
		_fail_later(id, "network", "client is not in the scene tree")
		return
	if _in_flight.size() >= max_in_flight:
		_fail_later(id, "busy", "too many requests in flight")
		return
	var req := HTTPRequest.new()
	req.timeout = timeout_seconds
	req.use_threads = false
	add_child(req)
	_in_flight[id] = req
	req.request_completed.connect(_on_completed.bind(id, kind, map_id, req), CONNECT_ONE_SHOT)
	var headers := PackedStringArray(["Accept: application/json", "User-Agent: KINETIC-Godot"])
	if method == HTTPClient.METHOD_POST:
		headers.append("Content-Type: application/json")
	var err := req.request(base_url.trim_suffix("/") + path, headers, method, body)
	if err != OK:
		_in_flight.erase(id)
		req.queue_free()
		_fail_later(id, "network", "could not start request (%s)" % error_string(err))


func _on_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray,
		id: int, kind: String, map_id: String, req: HTTPRequest) -> void:
	if not _in_flight.has(id):
		return
	_in_flight.erase(id)
	if is_instance_valid(req):
		req.queue_free()
	handle_response(id, kind, map_id, result, code, body)


## Turns a finished HTTP exchange into exactly one signal. Public so tests can feed it canned replies.
func handle_response(id: int, kind: String, map_id: String, result: int, code: int, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_TIMEOUT:
		request_failed.emit(id, "timeout", "no answer within %.0f s" % timeout_seconds)
		return
	if result != HTTPRequest.RESULT_SUCCESS:
		request_failed.emit(id, "network", "request failed (result %d)" % result)
		return
	if code < 200 or code >= 300:
		request_failed.emit(id, "http", "server answered %d" % code)
		return
	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK or not (json.data is Dictionary):
		request_failed.emit(id, "parse", "response is not a JSON object")
		return
	var data: Dictionary = json.data
	if kind == "submit":
		run_submitted.emit(id, data)
		return
	var raw: Variant = data.get("entries")
	if not (raw is Array):
		request_failed.emit(id, "parse", "response has no entries list")
		return
	var entries: Array = []
	for e in raw:
		if e is Dictionary:
			entries.append(e)
	top_fetched.emit(id, map_id, entries)


func _mock_submit(id: int, body: Dictionary) -> void:
	var key := [body["player_name"], body["map_id"]]
	var best := int(body["time_ms"])
	var kept := false
	for r in _mock_runs:
		if [r["player_name"], r["map_id"]] == key:
			if best < int(r["time_ms"]):
				r["time_ms"] = best
				r["team"] = body["team"]
			best = int(r["time_ms"])
			kept = true
			break
	if not kept:
		_mock_runs.append(body.duplicate())
	var rank := 1
	for r in _mock_runs:
		if r["map_id"] == body["map_id"] and int(r["time_ms"]) < best:
			rank += 1
	run_submitted.emit(id, {"rank": rank, "best_time_ms": best, "run_id": "mock-%d" % id, "mock": true})


func _mock_top(id: int, map_id: String, limit: int) -> void:
	var rows: Array = []
	for r in _mock_runs:
		if r["map_id"] == map_id:
			rows.append(r)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["time_ms"]) < int(b["time_ms"]))
	var entries: Array = []
	for i in mini(limit, rows.size()):
		entries.append({"rank": i + 1, "player_name": rows[i]["player_name"], "time_ms": int(rows[i]["time_ms"]), "team": rows[i]["team"]})
	top_fetched.emit(id, map_id, entries)
