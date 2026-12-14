## Child of the player CharacterBody3D (group "player"); drives animation blending.
class_name AnimationBlending
extends Node

signal state_changed(new_state: String, old_state: String)
signal blend_started(anim_name: String)
signal blend_completed(anim_name: String)

@export var blend_speed: float = 1.0
@export var idle_threshold: float = 0.1
@export var run_threshold: float = 0.6
@export var jump_blend_time: float = 0.25
@export var land_blend_time: float = 0.35
@export var crouch_blend_time: float = 0.2
@export var aim_blend_time: float = 0.15

var _current_state: String = "idle"
var _target_state: String = "idle"
var _blend_progress: float = 1.0
var _anim_player: AnimationPlayer = null
var _player: CharacterBody3D = null
var _last_speed: float = 0.0
var _is_aiming: bool = false
var _is_crouching: bool = false
var _is_jumping: bool = false
var _state_timer: float = 0.0

func _ready() -> void:
	add_to_group("animation_blending")
	_player = get_parent()
	if _player is CharacterBody3D:
		_player.add_to_group("player")
	_anim_player = _find_anim_player()
	_current_state = "idle"
	_target_state = "idle"
	_blend_progress = 1.0

func _find_anim_player() -> AnimationPlayer:
	var ap := get_node_or_null("AnimationPlayer") as AnimationPlayer
	if ap != null:
		return ap
	var nodes := get_tree().get_nodes_in_group("player")
	for n in nodes:
		if n is CharacterBody3D:
			var child := n.get_node_or_null("AnimationPlayer") as AnimationPlayer
			if child != null:
				return child
	return null

func _process(delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	_update_state()
	_update_blend(delta)

func _update_state() -> void:
	var speed: float = _player.velocity.length()
	_last_speed = speed
	_is_aiming = Input.is_action_pressed("aim")
	_is_crouching = Input.is_action_pressed("crouch")
	_is_jumping = _player.velocity.y < -0.5 or not _player.is_on_floor()

	var new_state: String = "idle"
	if _is_aiming:
		new_state = "aim"
	elif _is_crouching:
		new_state = "crouch"
	elif _is_jumping:
		new_state = "jump"
	elif speed > run_threshold:
		new_state = "run"
	elif speed > idle_threshold:
		new_state = "walk"
	else:
		new_state = "idle"

	if new_state != _target_state:
		_target_state = new_state
		_blend_progress = 0.0
		_state_timer = 0.0
		blend_started.emit(new_state)

func _update_blend(delta: float) -> void:
	if _blend_progress >= 1.0:
		return
	var blend_time: float = _get_blend_time(_target_state)
	if blend_time <= 0.0:
		_blend_progress = 1.0
		_apply_state()
		return
	_blend_progress = minf(_blend_progress + (delta * blend_speed) / blend_time, 1.0)
	if _blend_progress >= 1.0:
		_apply_state()
		blend_completed.emit(_target_state)

func _get_blend_time(state: String) -> float:
	match state:
		"jump":
			return jump_blend_time
		"land":
			return land_blend_time
		"crouch":
			return crouch_blend_time
		"aim":
			return aim_blend_time
		_:
			return 0.2

func _apply_state() -> void:
	if _current_state == _target_state:
		return
	var old_state: String = _current_state
	_current_state = _target_state
	state_changed.emit(_current_state, old_state)
	if _anim_player != null and is_instance_valid(_anim_player):
		var anim_name: String = _get_anim_name(_current_state)
		if _anim_player.has_animation(anim_name):
			_anim_player.play(anim_name, -1.0, 1.0 / maxf(blend_speed, 0.01))

func _get_anim_name(state: String) -> String:
	match state:
		"idle":
			return "idle"
		"walk":
			return "walk"
		"run":
			return "run"
		"jump":
			return "jump"
		"crouch":
			return "crouch"
		"aim":
			return "aim"
		_:
			return "idle"

func get_current_state() -> String:
	return _current_state

func get_target_state() -> String:
	return _target_state

func get_blend_progress() -> float:
	return _blend_progress

func set_state_forced(state: String) -> void:
	_target_state = state
	_blend_progress = 0.0
	_state_timer = 0.0
	blend_started.emit(state)

func reset() -> void:
	_current_state = "idle"
	_target_state = "idle"
	_blend_progress = 1.0
	_last_speed = 0.0
	_is_aiming = false
	_is_crouching = false
	_is_jumping = false
	_state_timer = 0.0
	state_changed.emit("idle", "idle")
