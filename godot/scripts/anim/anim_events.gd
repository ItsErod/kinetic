## Autoload: add as "AnimEvents" in Project Settings > Autoload.
extends Node

signal land
signal jump
signal attack
signal crouch
signal sprint
signal reload
signal hit
signal die

@export var land_delay: float = 0.0
@export var jump_delay: float = 0.0
@export var attack_delay: float = 0.0
@export var crouch_delay: float = 0.0
@export var sprint_delay: float = 0.0
@export var reload_delay: float = 0.0
@export var hit_delay: float = 0.0
@export var die_delay: float = 0.0

@export var require_on_ground: bool = true
@export var require_alive: bool = true
@export var require_not_crouched: bool = false

var _timers: Dictionary = {}
var _last_emit: Dictionary = {}
var _cooldown: float = 0.1

func _ready() -> void:
	add_to_group("anim_events")
	_timers = {"land": 0.0, "jump": 0.0, "attack": 0.0, "crouch": 0.0, "sprint": 0.0, "reload": 0.0, "hit": 0.0, "die": 0.0}
	_last_emit = {"land": -1.0, "jump": -1.0, "attack": -1.0, "crouch": -1.0, "sprint": -1.0, "reload": -1.0, "hit": -1.0, "die": -1.0}

func _process(delta: float) -> void:
	for key in _timers:
		if _timers[key] > 0.0:
			_timers[key] = maxf(0.0, _timers[key] - delta)

func _can_emit(event_name: String) -> bool:
	if require_alive:
		var player := get_tree().get_first_node_in_group("player")
		if player != null and "is_alive" in player:
			if not player.is_alive:
				return false
	if require_on_ground:
		var player := get_tree().get_first_node_in_group("player")
		if player != null and "is_on_floor" in player:
			if not player.is_on_floor:
				return false
	if require_not_crouched:
		var player := get_tree().get_first_node_in_group("player")
		if player != null and "is_crouched" in player:
			if player.is_crouched:
				return false
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_emit[event_name] < _cooldown:
		return false
	return true

func emit_land() -> void:
	if not _can_emit("land"):
		return
	_last_emit["land"] = Time.get_ticks_msec() / 1000.0
	_timers["land"] = land_delay
	land.emit()

func emit_jump() -> void:
	if not _can_emit("jump"):
		return
	_last_emit["jump"] = Time.get_ticks_msec() / 1000.0
	_timers["jump"] = jump_delay
	jump.emit()

func emit_attack() -> void:
	if not _can_emit("attack"):
		return
	_last_emit["attack"] = Time.get_ticks_msec() / 1000.0
	_timers["attack"] = attack_delay
	attack.emit()

func emit_crouch() -> void:
	if not _can_emit("crouch"):
		return
	_last_emit["crouch"] = Time.get_ticks_msec() / 1000.0
	_timers["crouch"] = crouch_delay
	crouch.emit()

func emit_sprint() -> void:
	if not _can_emit("sprint"):
		return
	_last_emit["sprint"] = Time.get_ticks_msec() / 1000.0
	_timers["sprint"] = sprint_delay
	sprint.emit()

func emit_reload() -> void:
	if not _can_emit("reload"):
		return
	_last_emit["reload"] = Time.get_ticks_msec() / 1000.0
	_timers["reload"] = reload_delay
	reload.emit()

func emit_hit() -> void:
	if not _can_emit("hit"):
		return
	_last_emit["hit"] = Time.get_ticks_msec() / 1000.0
	_timers["hit"] = hit_delay
	hit.emit()

func emit_die() -> void:
	if not _can_emit("die"):
		return
	_last_emit["die"] = Time.get_ticks_msec() / 1000.0
	_timers["die"] = die_delay
	die.emit()

func is_pending(event_name: String) -> bool:
	if event_name in _timers:
		return _timers[event_name] > 0.0
	return false

func reset_cooldowns() -> void:
	for key in _last_emit:
		_last_emit[key] = -1.0
	for key in _timers:
		_timers[key] = 0.0
