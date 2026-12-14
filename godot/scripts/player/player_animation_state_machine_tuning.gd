## Autoload or child of the player CharacterBody3D. Holds tuning values for animation transitions.

class_name PlayerAnimationStateMachineTuning
extends RefCounted

@export var idle_to_run_time: float = 0.15
@export var run_to_idle_time: float = 0.25
@export var idle_to_jump_time: float = 0.1
@export var jump_to_idle_time: float = 0.3
@export var run_to_jump_time: float = 0.12
@export var jump_to_run_time: float = 0.2
@export var idle_to_crouch_time: float = 0.2
@export var crouch_to_idle_time: float = 0.25
@export var run_to_crouch_time: float = 0.18
@export var crouch_to_run_time: float = 0.22
@export var idle_to_aim_time: float = 0.15
@export var aim_to_idle_time: float = 0.2
@export var run_to_aim_time: float = 0.1
@export var aim_to_run_time: float = 0.15
@export var idle_weight: float = 1.0
@export var run_weight: float = 1.0
@export var jump_weight: float = 1.0
@export var crouch_weight: float = 1.0
@export var aim_weight: float = 1.0
@export var blend_space_idle: String = "idle"
@export var blend_space_run: String = "run"
@export var blend_space_jump: String = "jump"
@export var blend_space_crouch: String = "crouch"
@export var blend_space_aim: String = "aim"

var _current_state: String = "idle"
var _transition_target: String = ""
var _transition_elapsed: float = 0.0
var _transition_duration: float = 0.0
var _in_transition: bool = false


func get_current_state() -> String:
	return _current_state


func get_transition_target() -> String:
	return _transition_target


func is_in_transition() -> bool:
	return _in_transition


func get_transition_progress() -> float:
	if not _in_transition or _transition_duration <= 0.0:
		return 1.0
	return clampf(_transition_elapsed / _transition_duration, 0.0, 1.0)


func request_transition(target_state: String) -> void:
	if target_state == _current_state:
		return
	_transition_target = target_state
	_transition_duration = _get_transition_time(_current_state, target_state)
	_transition_elapsed = 0.0
	_in_transition = true


func _get_transition_time(from_state: String, to_state: String) -> float:
	if from_state == "idle" and to_state == "run":
		return idle_to_run_time
	if from_state == "run" and to_state == "idle":
		return run_to_idle_time
	if from_state == "idle" and to_state == "jump":
		return idle_to_jump_time
	if from_state == "jump" and to_state == "idle":
		return jump_to_idle_time
	if from_state == "run" and to_state == "jump":
		return run_to_jump_time
	if from_state == "jump" and to_state == "run":
		return jump_to_run_time
	if from_state == "idle" and to_state == "crouch":
		return idle_to_crouch_time
	if from_state == "crouch" and to_state == "idle":
		return crouch_to_idle_time
	if from_state == "run" and to_state == "crouch":
		return run_to_crouch_time
	if from_state == "crouch" and to_state == "run":
		return crouch_to_run_time
	if from_state == "idle" and to_state == "aim":
		return idle_to_aim_time
	if from_state == "aim" and to_state == "idle":
		return aim_to_idle_time
	if from_state == "run" and to_state == "aim":
		return run_to_aim_time
	if from_state == "aim" and to_state == "run":
		return aim_to_run_time
	return 0.2


func get_state_weight(state_name: String) -> float:
	match state_name:
		"idle":
			return idle_weight
		"run":
			return run_weight
		"jump":
			return jump_weight
		"crouch":
			return crouch_weight
		"aim":
			return aim_weight
	return 1.0


func get_blend_space_name(state_name: String) -> String:
	match state_name:
		"idle":
			return blend_space_idle
		"run":
			return blend_space_run
		"jump":
			return blend_space_jump
		"crouch":
			return blend_space_crouch
		"aim":
			return blend_space_aim
	return state_name


func update(delta: float) -> void:
	if not _in_transition:
		return
	_transition_elapsed += delta
	if _transition_elapsed >= _transition_duration:
		_current_state = _transition_target
		_transition_target = ""
		_in_transition = false
		_transition_elapsed = 0.0
		_transition_duration = 0.0


func reset() -> void:
	_current_state = "idle"
	_transition_target = ""
	_transition_elapsed = 0.0
	_transition_duration = 0.0
	_in_transition = false
