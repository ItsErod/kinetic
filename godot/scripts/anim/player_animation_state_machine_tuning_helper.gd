## Autoload or child of the player CharacterBody3D; adds tuning signals and helpers.
extends Node3D

signal state_machine_started
signal state_machine_ended
signal transition_requested(from_state: String, to_state: String)

@export var blend_time: float = 0.25
@export var speed_scale: float = 1.0
@export var idle_threshold: float = 0.1
@export var run_threshold: float = 3.0
@export var air_time: float = 0.0
@export var crouch_blend: float = 0.3
@export var aim_blend: float = 0.2
@export var max_transitions_per_sec: int = 12

var _active: bool = false
var _last_state: String = "idle"
var _transition_count: int = 0
var _last_second: int = -1

func _ready() -> void:
	add_to_group("anim_tuning")
	add_to_group("anim_tuning_helper")
	_active = true
	_last_second = int(Time.get_ticks_msec() / 1000)
	_emit_started()

func _process(_delta: float) -> void:
	if not _active:
		return
	var sec := int(Time.get_ticks_msec() / 1000)
	if sec != _last_second:
		_last_second = sec
		_transition_count = 0

func _emit_started() -> void:
	state_machine_started.emit()

func _emit_ended() -> void:
	state_machine_ended.emit()

func set_state(new_state: String) -> void:
	if new_state == _last_state:
		return
	_transition_count += 1
	if _transition_count > max_transitions_per_sec:
		return
	transition_requested.emit(_last_state, new_state)
	_last_state = new_state
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("set_animation_state"):
		player.set_animation_state(new_state)

func get_state() -> String:
	return _last_state

func adjust_blend_time(value: float) -> void:
	blend_time = maxf(0.0, value)

func adjust_speed_scale(value: float) -> void:
	speed_scale = maxf(0.1, value)

func adjust_idle_threshold(value: float) -> void:
	idle_threshold = maxf(0.0, value)

func adjust_run_threshold(value: float) -> void:
	run_threshold = maxf(0.0, value)

func adjust_crouch_blend(value: float) -> void:
	crouch_blend = clampf(value, 0.0, 1.0)

func adjust_aim_blend(value: float) -> void:
	aim_blend = clampf(value, 0.0, 1.0)

func set_max_transitions_per_sec(value: int) -> void:
	max_transitions_per_sec = maxi(1, value)

func get_settings() -> Dictionary:
	return {
		"blend_time": blend_time,
		"speed_scale": speed_scale,
		"idle_threshold": idle_threshold,
		"run_threshold": run_threshold,
		"air_time": air_time,
		"crouch_blend": crouch_blend,
		"aim_blend": aim_blend,
		"max_transitions_per_sec": max_transitions_per_sec,
	}

func apply_settings(data: Dictionary) -> void:
	if data.has("blend_time"):
		blend_time = float(data["blend_time"])
	if data.has("speed_scale"):
		speed_scale = float(data["speed_scale"])
	if data.has("idle_threshold"):
		idle_threshold = float(data["idle_threshold"])
	if data.has("run_threshold"):
		run_threshold = float(data["run_threshold"])
	if data.has("air_time"):
		air_time = float(data["air_time"])
	if data.has("crouch_blend"):
		crouch_blend = float(data["crouch_blend"])
	if data.has("aim_blend"):
		aim_blend = float(data["aim_blend"])
	if data.has("max_transitions_per_sec"):
		max_transitions_per_sec = int(data["max_transitions_per_sec"])

func activate() -> void:
	_active = true
	_emit_started()

func deactivate() -> void:
	if not _active:
		return
	_active = false
	_emit_ended()

func is_active() -> bool:
	return _active

func get_transition_count() -> int:
	return _transition_count

func reset_transitions() -> void:
	_transition_count = 0
	_last_second = int(Time.get_ticks_msec() / 1000)
