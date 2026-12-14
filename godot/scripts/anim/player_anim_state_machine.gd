## Wire as a child of the player CharacterBody3D (group "player").
extends Node3D

@export var idle_anim: Animation
@export var run_anim: Animation
@export var jump_anim: Animation
@export var crouch_anim: Animation

var _anim_player: AnimationPlayer
var _state: String = "idle"
var _last_state: String = "idle"
var _is_crouching: bool = false
var _is_jumping: bool = false
var _speed: float = 0.0

const IDLE_SPEED_THRESHOLD: float = 0.1
const RUN_SPEED_THRESHOLD: float = 1.0

func _ready() -> void:
	add_to_group("player_anim")
	_find_anim_player()
	_register_actions()
	_update_state()

func _find_anim_player() -> void:
	_anim_player = null
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var nodes := get_tree().get_nodes_in_group("player")
	for node in nodes:
		if node is AnimationPlayer:
			_anim_player = node
			break
		if node.has_method("get_node") and node.get_node_or_null("AnimationPlayer") is AnimationPlayer:
			_anim_player = node.get_node("AnimationPlayer")
			break
	if _anim_player == null:
		var found := _find_child_anim_player(player)
		if found != null:
			_anim_player = found

func _find_child_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var result := _find_child_anim_player(child)
		if result != null:
			return result
	return null

func _register_actions() -> void:
	if not InputMap.has_action("anim_idle"):
		InputMap.add_action("anim_idle")
	if not InputMap.has_action("anim_run"):
		InputMap.add_action("anim_run")
	if not InputMap.has_action("anim_jump"):
		InputMap.add_action("anim_jump")

func _process(_delta: float) -> void:
	_read_player_state()
	_update_state()

func _read_player_state() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if "velocity" in player:
		var vel: Vector3 = player.velocity
		vel.y = 0.0
		_speed = vel.length()
		_is_jumping = vel.y > 1.0 or not player.is_on_floor()
	else:
		_speed = 0.0
		_is_jumping = false
	_is_crouching = Input.is_action_pressed("crouch")

func _update_state() -> void:
	var new_state := _determine_state()
	if new_state != _state:
		_state = new_state
		_play_state()

func _determine_state() -> String:
	if _is_jumping:
		return "jump"
	if _is_crouching:
		return "crouch"
	if _speed > RUN_SPEED_THRESHOLD:
		return "run"
	if _speed > IDLE_SPEED_THRESHOLD:
		return "walk"
	return "idle"

func _play_state() -> void:
	if _anim_player == null:
		return
	var anim_name := _state
	if anim_name == "walk":
		anim_name = "run"
	var clip: Animation = _get_clip(anim_name)
	if clip != null:
		_anim_player.play(anim_name)
	elif _anim_player.has_animation(anim_name):
		_anim_player.play(anim_name)
	_last_state = _state

func _get_clip(state: String) -> Animation:
	match state:
		"idle":
			return idle_anim
		"run":
			return run_anim
		"jump":
			return jump_anim
		"crouch":
			return crouch_anim
	return null

func get_current_state() -> String:
	return _state

func set_state(state: String) -> void:
	_state = state
	_play_state()

func force_idle() -> void:
	_state = "idle"
	_speed = 0.0
	_is_jumping = false
	_is_crouching = false
	_play_state()

func force_run() -> void:
	_state = "run"
	_speed = 5.0
	_is_jumping = false
	_is_crouching = false
	_play_state()

func force_jump() -> void:
	_state = "jump"
	_is_jumping = true
	_play_state()

func force_crouch() -> void:
	_state = "crouch"
	_is_crouching = true
	_is_jumping = false
	_play_state()

func is_in_state(state: String) -> bool:
	return _state == state

func is_crouching() -> bool:
	return _is_crouching

func is_jumping() -> bool:
	return _is_jumping

func get_speed() -> float:
	return _speed

func _exit_tree() -> void:
	remove_from_group("player_anim")
