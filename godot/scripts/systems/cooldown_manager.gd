## Autoload or child node; group "cooldown_manager".
class_name CooldownManager
extends Node

signal cooldown_started(key: String, duration: float)
signal cooldown_finished(key: String)

var _cooldowns: Dictionary = {}
var _durations: Dictionary = {}

func _ready() -> void:
	add_to_group("cooldown_manager")

static func make_key(owner: Object, name: String) -> String:
	if owner == null:
		return name
	return str(owner.get_instance_id()) + ":" + name

func start(key: String, duration: float) -> void:
	if duration <= 0.0:
		return
	_cooldowns[key] = 0.0
	_durations[key] = duration
	cooldown_started.emit(key, duration)

func is_ready(key: String) -> bool:
	return not _cooldowns.has(key)

func remaining(key: String) -> float:
	if not _cooldowns.has(key):
		return 0.0
	var elapsed: float = _cooldowns[key]
	var dur: float = _durations.get(key, 0.0)
	return maxf(0.0, dur - elapsed)

func fraction(key: String) -> float:
	if not _cooldowns.has(key):
		return 1.0
	var elapsed: float = _cooldowns[key]
	var dur: float = _durations.get(key, 0.0)
	if dur <= 0.0:
		return 1.0
	return clampf(elapsed / dur, 0.0, 1.0)

func cancel(key: String) -> void:
	if _cooldowns.has(key):
		_cooldowns.erase(key)
		_durations.erase(key)

func clear() -> void:
	_cooldowns.clear()
	_durations.clear()

func _process(delta: float) -> void:
	if _cooldowns.is_empty():
		return
	var finished: Array[String] = []
	for key in _cooldowns:
		_cooldowns[key] += delta
		var dur: float = _durations.get(key, 0.0)
		if _cooldowns[key] >= dur:
			finished.append(key)
	for key in finished:
		_cooldowns.erase(key)
		_durations.erase(key)
		cooldown_finished.emit(key)
