## Pure helper: feedback capture contract shared by game and bot site pusher.
extends RefCounted

const REQUIRED_KEYS: Array = ["version", "timestamp", "player_position", "player_velocity", "scene"]
const OPTIONAL_KEYS: Array = ["anim_state", "health", "ammo", "fps", "note", "last_events", "yaw_deg", "pitch_deg", "speed", "on_floor"]

static func validate(d: Dictionary) -> Array:
	var problems: Array = []
	for key in REQUIRED_KEYS:
		if not d.has(key):
			problems.append("missing required key: " + key)
	if d.has("version"):
		if not (d["version"] is String) or String(d["version"]).strip_edges().is_empty():
			problems.append("version empty")
	if d.has("timestamp"):
		var ts: String = str(d["timestamp"])
		if Time.get_unix_time_from_datetime_string(ts) == 0:
			problems.append("timestamp not parsable")
	if d.has("player_position"):
		if not _is_vec3(d["player_position"]):
			problems.append("player_position not an array of 3 numbers")
	return problems

static func sanitize(value) -> Variant:
	if value is Vector2:
		return [float(value.x), float(value.y)]
	if value is Vector3:
		return [float(value.x), float(value.y), float(value.z)]
	if value is Color:
		return [float(value.r), float(value.g), float(value.b), float(value.a)]
	if value is NodePath:
		return String(value)
	if value is StringName:
		return String(value)
	if value is Dictionary:
		var out: Dictionary = {}
		for k in value:
			out[str(k)] = sanitize(value[k])
		return out
	if value is Array:
		var out: Array = []
		for v in value:
			out.append(sanitize(v))
		return out
	if value is float or value is int:
		return value
	if value is bool:
		return value
	if value is String:
		return value
	return null

static func folder_name(now: Dictionary) -> String:
	var y: int = int(now.get("year", 0))
	var m: int = int(now.get("month", 0))
	var d: int = int(now.get("day", 0))
	var h: int = int(now.get("hour", 0))
	var mi: int = int(now.get("minute", 0))
	var s: int = int(now.get("second", 0))
	return "%04d%02d%02d_%02d%02d%02d" % [y, m, d, h, mi, s]

static func to_job_line(d: Dictionary) -> String:
	var ver: String = str(d.get("version", "?"))
	var pos: Array = []
	if d.has("player_position") and d["player_position"] is Array:
		pos = d["player_position"]
	elif d.has("player_position") and d["player_position"] is Vector3:
		pos = [float(d["player_position"].x), float(d["player_position"].y), float(d["player_position"].z)]
	var px: float = float(pos[0]) if pos.size() > 0 else 0.0
	var py: float = float(pos[1]) if pos.size() > 1 else 0.0
	var pz: float = float(pos[2]) if pos.size() > 2 else 0.0
	var spd: float = float(d.get("speed", 0.0))
	var on_floor: bool = bool(d.get("on_floor", false))
	var note: String = str(d.get("note", ""))
	var line: String = "v%s at (%.1f, %.1f, %.1f) speed %.1f on_floor %s" % [ver, px, py, pz, spd, str(on_floor).to_lower()]
	if note.strip_edges().length() > 0:
		line += ": " + note.strip_edges()
	return line

static func self_test() -> bool:
	var ok: bool = true
	var good: Dictionary = {
		"version": "0.2.0-dev.57",
		"timestamp": "2026-12-13T12:00:00",
		"player_position": [12.0, 1.0, -30.5],
		"player_velocity": [0.0, 0.0, 0.0],
		"scene": "arena",
	}
	if validate(good).size() != 0:
		ok = false
	var bad: Dictionary = {
		"version": "",
		"timestamp": "not-a-date",
		"player_position": [1.0, 2.0],
		"player_velocity": [0.0, 0.0, 0.0],
		"scene": "arena",
	}
	if validate(bad).size() < 3:
		ok = false
	var v3: Vector3 = Vector3(1.0, 2.0, 3.0)
	var sv: Variant = sanitize(v3)
	if not (sv is Array) or sv.size() != 3:
		ok = false
	var c: Color = Color(1.0, 0.5, 0.25, 1.0)
	var sc: Variant = sanitize(c)
	if not (sc is Array) or sc.size() != 4:
		ok = false
	var np: NodePath = NodePath("a/b")
	if sanitize(np) != "a/b":
		ok = false
	var sn: StringName = &"hello"
	if sanitize(sn) != "hello":
		ok = false
	var nested: Dictionary = {"pos": v3, "list": [1, 2, 3]}
	var sn2: Variant = sanitize(nested)
	if not (sn2 is Dictionary):
		ok = false
	var fn: String = folder_name({"year": 2026, "month": 12, "day": 13, "hour": 9, "minute": 5, "second": 7})
	if fn != "20261213_090507":
		ok = false
	var jl: String = to_job_line(good)
	if not jl.begins_with("v0.2.0-dev.57 at (12.0, 1.0, -30.5)"):
		ok = false
	return ok

static func _is_vec3(v) -> bool:
	if v is Vector3:
		return true
	if v is Array and v.size() == 3:
		for i in range(3):
			if not (v[i] is float or v[i] is int):
				return false
		return true
	return false
