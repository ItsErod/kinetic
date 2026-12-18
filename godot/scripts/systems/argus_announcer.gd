## Autoload: ARGUS announcer. Picks the next lore line for a game event.
## Wire as an autoload in project.godot (name: ArgusAnnouncer).

extends RefCounted

const LINES_PATH := "res://godot/scripts/systems/argus_lines.gd"
const MIN_GAP_DEFAULT := 2.0
const KILL_DEATH_CHANCE := 0.1
const GLOBAL_MIN_GAP := 1.5

var muted := false
var seed_value := 12345

var _rng := RandomNumberGenerator.new()
var _last_two: Dictionary = {}
var _last_time: Dictionary = {}
var _last_global_time := -1000.0
var _lines: Dictionary = {}
var _min_gap: Dictionary = {}
var _loaded := false


func _init() -> void:
	_rng.seed = seed_value
	_load_lines()


func _load_lines() -> void:
	if _loaded:
		return
	_loaded = true
	_min_gap = {
		"spawn": MIN_GAP_DEFAULT,
		"match_start": MIN_GAP_DEFAULT,
		"match_end": MIN_GAP_DEFAULT,
		"score_update": MIN_GAP_DEFAULT,
		"kill": MIN_GAP_DEFAULT,
		"death": MIN_GAP_DEFAULT,
		"movement": MIN_GAP_DEFAULT,
		"tutorial": MIN_GAP_DEFAULT,
		"hub_pa": MIN_GAP_DEFAULT,
	}
	if not ResourceLoader.exists(LINES_PATH):
		return
	var script: GDScript = load(LINES_PATH)
	if script == null:
		return
	var obj: Object = script.new()
	if obj == null:
		return
	if "get_lines" in obj:
		var raw: Dictionary = obj.get_lines()
		for cat: String in raw:
			_lines[cat] = raw[cat]
	if "get_min_gap" in obj:
		var gaps: Dictionary = obj.get_min_gap()
		for cat: String in gaps:
			_min_gap[cat] = gaps[cat]


func pick(event: String, args: Dictionary, now_s: float) -> Dictionary:
	if muted:
		return {}
	if now_s - _last_global_time < GLOBAL_MIN_GAP:
		return {}
	if event == "kill" or event == "death":
		if _rng.randf() >= KILL_DEATH_CHANCE:
			return {}
	var cat := _category(event, args)
	if cat == "":
		return {}
	var pool: Array = _lines.get(cat, [])
	if pool.is_empty():
		return {}
	var gap: float = _min_gap.get(cat, MIN_GAP_DEFAULT)
	if now_s - _last_time.get(cat, -1000.0) < gap:
		return {}
	var last_two: Array = _last_two.get(cat, [])
	var candidates: Array = []
	for i: int in pool.size():
		var line: Dictionary = pool[i]
		if line.get("glitch", false):
			continue
		var line_id: String = str(line.get("id", ""))
		if last_two.has(line_id):
			continue
		candidates.append(line)
	if candidates.is_empty():
		for i: int in pool.size():
			var line: Dictionary = pool[i]
			if line.get("glitch", false):
				continue
			candidates.append(line)
	if candidates.is_empty():
		return {}
	var chosen: Dictionary = candidates[_rng.randi_range(0, candidates.size() - 1)]
	var line_id: String = str(chosen.get("id", ""))
	var text: String = str(chosen.get("text", ""))
	_last_two[cat] = [line_id, last_two[0]] if last_two.size() > 0 else [line_id]
	_last_time[cat] = now_s
	_last_global_time = now_s
	return {"id": line_id, "text": text}


func _category(event: String, args: Dictionary) -> String:
	match event:
		"spawn":
			return "spawn"
		"match_start":
			return "match_start"
		"match_end":
			return "match_end"
		"score_update":
			return "score_update"
		"kill":
			return "kill"
		"death":
			return "death"
		"movement":
			return "movement"
		"tutorial":
			return "tutorial"
		"hub_pa":
			return "hub_pa"
		_:
			return ""


func set_muted(value: bool) -> void:
	muted = value


func set_seed(value: int) -> void:
	seed_value = value
	_rng.seed = value


func reset() -> void:
	_last_two.clear()
	_last_time.clear()
	_last_global_time = -1000.0
