## Child of the player CharacterBodyD; manages smooth animation blending.
extends Node

@export var blend_time: float = 0.25
@export var blend_curve: float = 1.0
@export var idle_anim: String = "idle"
@export var run_anim: String = "run"
@export var jump_anim: String = "jump"
@export var crouch_anim: String = "crouch"
@export var reload_anim: String = "reload"

var _anims_by_type: Dictionary = {}
var _current_type: String = ""
var _current_anim: String = ""
var _blend_timer: float = 0.0
var _from_anim: String = ""
var _to_anim: String = ""
var _anim_player: AnimationPlayer = null
var _player: CharacterBody3D = null
var _last_velocity: Vector3 = Vector3.ZERO
var _last_crouch: bool = false
var _last_reloading: bool = false


func _ready() -> void:
	_build_groups()
	_player = get_parent()
	if _player is CharacterBody3D:
		_player.add_to_group("player")
	_anim_player = _find_anim_player()
	_current_type = "idle"
	_current_anim = idle_anim


func _process(delta: float) -> void:
	if _blend_timer > 0.0:
		_blend_timer = maxf(0.0, _blend_timer - delta)
		_apply_blend()
	_detect_state()


func _build_groups() -> void:
	_anims_by_type = {
		"idle": [idle_anim],
		"run": [run_anim],
		"jump": [jump_anim],
		"crouch": [crouch_anim],
		"reload": [reload_anim],
	}


func _find_anim_player() -> AnimationPlayer:
	var p := get_parent()
	if p == null:
		return null
	var ap := p.get_node_or_null("AnimationPlayer")
	if ap is AnimationPlayer:
		return ap
	return null


func _detect_state() -> void:
	if _player == null:
		return
	var vel: Vector3 = _player.velocity
	_last_velocity = vel
	var crouching: bool = false
	if "is_crouched" in _player:
		crouching = bool(_player.get("is_crouched"))
	_last_crouch = crouching
	var reloading: bool = false
	if "is_reloading" in _player:
		reloading = bool(_player.get("is_reloading"))
	_last_reloading = reloading

	var new_type: String = "idle"
	if reloading:
		new_type = "reload"
	elif crouching:
		new_type = "crouch"
	elif vel.y < -0.5:
		new_type = "jump"
	elif vel.length() > 1.0:
		new_type = "run"

	if new_type != _current_type:
		_current_type = new_type
		_start_blend(new_type)


func _start_blend(type: String) -> void:
	if type == "idle" and _current_anim == idle_anim:
		return
	if type == "run" and _current_anim == run_anim:
		return
	if type == "jump" and _current_anim == jump_anim:
		return
	if type == "crouch" and _current_anim == crouch_anim:
		return
	if type == "reload" and _current_anim == reload_anim:
		return

	_from_anim = _current_anim
	_to_anim = _pick_anim(type)
	_current_anim = _to_anim
	_blend_timer = blend_time
	_apply_blend()


func _pick_anim(type: String) -> String:
	var arr: Array = _anims_by_type.get(type, [])
	if arr.is_empty():
		return idle_anim
	return str(arr[0])


func _apply_blend() -> void:
	if _anim_player == null:
		return
	if _blend_timer <= 0.0:
		_finish_blend()
		return
	var t: float = 1.0 - (_blend_timer / maxf(blend_time, 0.001))
	var eased: float = _ease(t)
	_anim_player.blend_from_current_to(_to_anim, blend_time * eased, 1.0)


func _finish_blend() -> void:
	if _anim_player == null:
		return
	if _anim_player.has_method("play"):
		_anim_player.play(_to_anim)


func _ease(t: float) -> float:
	if blend_curve <= 0.0:
		return t
	return pow(t, blend_curve)


func set_anim_type(type: String) -> void:
	_current_type = type
	_start_blend(type)


func get_current_type() -> String:
	return _current_type


func get_current_anim() -> String:
	return _current_anim


func get_anims_for_type(type: String) -> Array:
	return _anims_by_type.get(type, [])


func add_anim_to_type(type: String, anim_name: String) -> void:
	var arr: Array = _anims_by_type.get(type, [])
	if not arr.has(anim_name):
		arr.append(anim_name)
	_anims_by_type[type] = arr
