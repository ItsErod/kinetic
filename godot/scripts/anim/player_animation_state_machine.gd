## Child of the player CharacterBody3D (group "player"). Owns the AnimationPlayer and drives states.
extends Node3D

const IDLE := "idle"
const RUN := "run"
const JUMP := "jump"
const SLIDE := "slide"
const ATTACK := "attack"

var _player: CharacterBody3D
var _anim: AnimationPlayer
var _anim_tree: AnimationTree
var _states: Dictionary = {}
var _transitions: Array = []
var _current_state: String = IDLE
var _anim_len: float = 0.0
var _attack_t: float = 0.0
var _slide_t: float = 0.0
var _jump_t: float = 0.0
var _grounded: bool = true
var _speed: float = 0.0
var _firing: bool = false
var _crouching: bool = false
var _moving: bool = false
var _last: String = IDLE

func _ready() -> void:
	add_to_group("player_animations")
	_player = get_tree().get_first_node_in_group("player")
	if _player == null:
		return
	_anim = _find_anim_player(_player)
	_anim_tree = _find_anim_tree(_player)
	_register_states()
	_register_transitions()
	_current_state = IDLE
	_last = IDLE
	_apply_state(IDLE)

func _find_anim_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root
	for c in root.get_children():
		if c is AnimationPlayer:
			return c
		var r := _find_anim_player(c)
		if r != null:
			return r
	return null

func _find_anim_tree(root: Node) -> AnimationTree:
	if root is AnimationTree:
		return root
	for c in root.get_children():
		if c is AnimationTree:
			return c
		var r := _find_anim_tree(c)
		if r != null:
			return r
	return null

func _register_states() -> void:
	_states[IDLE] = {"len": 1.0, "loop": true}
	_states[RUN] = {"len": 1.0, "loop": true}
	_states[JUMP] = {"len": 0.8, "loop": false}
	_states[SLIDE] = {"len": 0.6, "loop": false}
	_states[ATTACK] = {"len": 0.5, "loop": false}

func _register_transitions() -> void:
	_add(IDLE, RUN, "moving")
	_add(IDLE, JUMP, "jump")
	_add(IDLE, SLIDE, "slide")
	_add(IDLE, ATTACK, "fire")
	_add(RUN, IDLE, "not_moving")
	_add(RUN, JUMP, "jump")
	_add(RUN, SLIDE, "slide")
	_add(RUN, ATTACK, "fire")
	_add(JUMP, IDLE, "land")
	_add(JUMP, ATTACK, "fire")
	_add(SLIDE, IDLE, "stand")
	_add(SLIDE, ATTACK, "fire")
	_add(ATTACK, IDLE, "done")
	_add(ATTACK, RUN, "moving")

func _add(from: String, to: String, cond: String) -> void:
	_transitions.append({"from": from, "to": to, "cond": cond})

func _process(delta: float) -> void:
	if _player == null:
		return
	_update_inputs()
	_update_timers(delta)
	_resolve_state()
	_apply_state(_current_state)

func _update_inputs() -> void:
	_grounded = _player.is_on_floor()
	_speed = _player.velocity.length()
	_moving = _speed > 1.5
	_firing = Input.is_action_pressed("fire")
	_crouching = Input.is_action_pressed("crouch")

func _update_timers(delta: float) -> void:
	if _current_state == ATTACK:
		_attack_t += delta
		if _attack_t >= _states[ATTACK]["len"]:
			_attack_t = 0.0
	if _current_state == SLIDE:
		_slide_t += delta
		if _slide_t >= _states[SLIDE]["len"]:
			_slide_t = 0.0
	if _current_state == JUMP:
		_jump_t += delta
		if _jump_t >= _states[JUMP]["len"]:
			_jump_t = 0.0

func _resolve_state() -> void:
	var next := _current_state
	if _firing:
		next = ATTACK
	elif not _grounded:
		next = JUMP
	elif _crouching and _moving:
		next = SLIDE
	elif _moving:
		next = RUN
	else:
		next = IDLE
	_current_state = next

func _apply_state(state: String) -> void:
	if state == _last:
		return
	_last = state
	_anim_len = _states[state]["len"]
	if _anim_tree != null:
		var node: Node = _anim_tree.get("animation_root")
		if node != null and node.has_method("set_animation"):
			node.set_animation(state)
		if _anim_tree.has_method("advance"):
			_anim_tree.advance(0.0)
	elif _anim != null:
		if _anim.has_animation(state):
			_anim.play(state)
	_emit(state)

func _emit(state: String) -> void:
	var ev := get_tree().get_first_node_in_group("game_events")
	if ev != null and ev.has_method("emit_event"):
		ev.emit_event("player_anim", state)
