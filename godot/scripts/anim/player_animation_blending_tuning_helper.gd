## Child of the player CharacterBody3D. Groups animations and exposes blend tuning.

extends Node3D

signal blend_started(anim_name: String, from_name: String, to_name: String)
signal blend_completed(anim_name: String, duration: float)

@export var idle_blend_time: float = 0.2
@export var run_blend_time: float = 0.15
@export var jump_blend_time: float = 0.1
@export var crouch_blend_time: float = 0.25
@export var reload_blend_time: float = 0.3
@export var death_blend_time: float = 0.5

var _anim_groups: Dictionary = {}
var _current_anim: String = ""
var _blend_active: bool = false
var _blend_start_time: float = 0.0
var _blend_duration: float = 0.0
var _from_anim: String = ""
var _to_anim: String = ""
var _player: CharacterBody3D = null
var _anim_node: AnimationPlayer = null


func _ready() -> void:
	_player = get_parent()
	if _player == null:
		return
	_anim_node = _find_anim_player()
	_register_groups()
	_connect_signals()


func _find_anim_player() -> AnimationPlayer:
	var node := get_parent()
	if node == null:
		return null
	var found := node.get_node_or_null("AnimationPlayer")
	if found != null and found is AnimationPlayer:
		return found
	return null


func _register_groups() -> void:
	_anim_groups = {
		"locomotion": ["idle", "run", "walk", "sprint"],
		"combat": ["fire", "reload", "aim"],
		"interaction": ["crouch", "jump", "land", "death"],
	}


func _connect_signals() -> void:
	if _anim_node == null:
		return
	if _anim_node.animation_finished.is_connected(_on_animation_finished):
		return
	_anim_node.animation_finished.connect(_on_animation_finished)


func _on_animation_finished(anim_name: String) -> void:
	if _blend_active:
		_blend_active = false
		blend_completed.emit(_to_anim, _blend_duration)


func get_group(anim_type: String) -> Array:
	if _anim_groups.has(anim_type):
		return _anim_groups[anim_type]
	return []


func get_group_names() -> Array:
	return _anim_groups.keys()


func start_blend(from_name: String, to_name: String, duration: float) -> void:
	if _anim_node == null:
		return
	if duration <= 0.0:
		duration = 0.1
	_from_anim = from_name
	_to_anim = to_name
	_blend_duration = duration
	_blend_start_time = Time.get_ticks_msec() / 1000.0
	_blend_active = true
	blend_started.emit(to_name, from_name, to_name)
	_anim_node.play(to_name, -1.0, duration)


func get_blend_progress() -> float:
	if not _blend_active:
		return 1.0
	var elapsed: float = Time.get_ticks_msec() / 1000.0 - _blend_start_time
	if _blend_duration <= 0.0:
		return 1.0
	return clampf(elapsed / _blend_duration, 0.0, 1.0)


func get_current_anim() -> String:
	return _current_anim


func set_current_anim(anim_name: String) -> void:
	_current_anim = anim_name


func get_blend_time_for(anim_name: String) -> float:
	match anim_name:
		"idle", "walk":
			return idle_blend_time
		"run", "sprint":
			return run_blend_time
		"jump", "land":
			return jump_blend_time
		"crouch":
			return crouch_blend_time
		"reload":
			return reload_blend_time
		"death":
			return death_blend_time
		_:
			return 0.2


func apply_blend_to(anim_name: String) -> void:
	var duration: float = get_blend_time_for(anim_name)
	start_blend(_current_anim, anim_name, duration)
	_current_anim = anim_name


func is_blending() -> bool:
	return _blend_active


func get_from_anim() -> String:
	return _from_anim


func get_to_anim() -> String:
	return _to_anim


func reset() -> void:
	_blend_active = false
	_current_anim = ""
	_from_anim = ""
	_to_anim = ""
	_blend_duration = 0.0
	_blend_start_time = 0.0


func get_tuning_summary() -> String:
	var lines: Array = []
	lines.append("Idle: " + str(idle_blend_time))
	lines.append("Run: " + str(run_blend_time))
	lines.append("Jump: " + str(jump_blend_time))
	lines.append("Crouch: " + str(crouch_blend_time))
	lines.append("Reload: " + str(reload_blend_time))
	lines.append("Death: " + str(death_blend_time))
	return "\n".join(lines)


func _process(_delta: float) -> void:
	if _blend_active:
		var elapsed: float = Time.get_ticks_msec() / 1000.0 - _blend_start_time
		if elapsed >= _blend_duration:
			_blend_active = false
			blend_completed.emit(_to_anim, _blend_duration)
