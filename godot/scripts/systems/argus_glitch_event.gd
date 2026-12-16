## Autoload or child of the match root; schedules Season 0 ARGUS glitch events.
extends Node

signal glitch_started(kind: String, line_id: int)
signal glitch_ended

@export var enabled: bool = true
@export var seed: int = 7

var _rng: RandomNumberGenerator
var _match_time: float = 0.0
var _match_duration: float = 600.0
var _scheduled: Array[float] = []
var _active: bool = false
var _active_kind: String = ""
var _active_line_id: int = -1
var _glitch_timer: float = 0.0
var _glitch_duration: float = 0.0
var _lines: Array[String] = []
var _line_count: int = 0

## Called when the node is added to the scene tree; prints readiness message.
func _ready() -> void:
	_rng = RandomNumberGenerator.new()
	_rng.seed = seed
	_load_lines()
	_schedule()
	set_process(true)

func _load_lines() -> void:
	_lines = []
	_line_count = 0
	var path := "res://godot/scripts/systems/argus_lines.gd"
	if ResourceLoader.exists(path):
		var res = ResourceLoader.load(path)
		if res != null and "get_lines" in res:
			var arr = res.get_lines()
			if arr is Array:
				for item in arr:
					if item is String:
						_lines.append(item)
	_line_count = _lines.size()
	if _line_count == 0:
		_lines = ["GLITCH", "STATIC", "NOISE"]
		_line_count = 3

func _schedule() -> void:
	_scheduled = []
	var count := 1
	if _rng.randf() < 0.5:
		count = 2
	var lo := 60.0
	var hi := _match_duration - 60.0
	if hi <= lo:
		hi = lo + 1.0
	for i in count:
		var t := lo + _rng.randf() * (hi - lo)
		_scheduled.append(t)
	_scheduled.sort()

func _process(delta: float) -> void:
	if not enabled:
		return
	_match_time += delta
	if _active:
		_glitch_timer -= delta
		if _glitch_timer <= 0.0:
			_end_glitch()
		return
	if _scheduled.size() > 0 and _match_time >= _scheduled[0]:
		_scheduled.pop_front()
		_start_glitch()

func _start_glitch() -> void:
	var kinds := ["lights", "screens", "line", "all"]
	_active_kind = kinds[_rng.randi() % kinds.size()]
	_glitch_duration = 0.6 + _rng.randf() * 1.9
	_glitch_timer = _glitch_duration
	_active = true
	_active_line_id = -1
	if _active_kind == "line" or _active_kind == "all":
		_active_line_id = _rng.randi() % _line_count
	if _active_kind == "lights":
		_try_flicker()
	glitch_started.emit(_active_kind, _active_line_id)

func _end_glitch() -> void:
	_active = false
	glitch_ended.emit()

## Attempts to trigger a flicker effect on all relevant nodes.
func _try_flicker() -> void:
	var nodes := get_tree().get_nodes_in_group("practical_flicker")
	for n in nodes:
		if n.has_method("blackout"):
			n.blackout(0.4)
