extends Node

signal mantle_started
signal mantle_ended

const Tuning = preload("res://scripts/tuning.gd")
const MANTLE := &"mantle"
const DEFAULT_SPEED := 1.0
const DEFAULT_BLEND := 0.08

@export var animation_speed: float = DEFAULT_SPEED
@export var blend_time: float = DEFAULT_BLEND
@export var animation_player: AnimationPlayer

var is_mantling := false
var _runner: Node
var _playing: AnimationPlayer
var _previous: StringName
var _remaining := 0.0


func _ready() -> void:
	add_to_group("player_animations")
	set_process(false)
	# A parent runner joins its group after its children become ready.
	_bind_runner.call_deferred()


func _bind_runner() -> void:
	if not is_inside_tree() or is_instance_valid(_runner):
		return
	_runner = get_tree().get_first_node_in_group("player")
	if _runner == null:
		return
	if _runner.has_signal(&"mantle_started"):
		_runner.connect(&"mantle_started", _on_start)
	if _runner.has_signal(&"mantled"):
		_runner.connect(&"mantled", _on_end)
	_runner.tree_exiting.connect(end_mantle)


func _on_start(_player: Node) -> void:
	start_mantle()


func _on_end(_player: Node) -> void:
	end_mantle()


func _find_player() -> AnimationPlayer:
	if is_instance_valid(animation_player):
		return animation_player
	if is_instance_valid(_runner):
		for child in _runner.find_children("*", "AnimationPlayer", true, false):
			var candidate := child as AnimationPlayer
			if candidate != null and candidate.has_animation(MANTLE):
				return candidate
	return null


func start_mantle() -> void:
	if is_mantling or not is_inside_tree():
		return
	is_mantling = true
	var speed := animation_speed if animation_speed > 0.0 else DEFAULT_SPEED
	_remaining = Tuning.MANTLE_DURATION / speed
	var player := _find_player()
	if player != null and player.has_animation(MANTLE):
		_playing = player
		_previous = player.current_animation
		player.animation_finished.connect(_on_animation_finished)
		player.play(MANTLE, maxf(blend_time, 0.0), speed)
	set_process(true)
	mantle_started.emit()


func _process(delta: float) -> void:
	if is_instance_valid(_playing) and _playing.is_playing() and _playing.has_animation(MANTLE):
		if _playing.current_animation != MANTLE:
			end_mantle()
			return
		var clip := _playing.get_animation(MANTLE)
		if clip != null and clip.loop_mode == Animation.LOOP_NONE:
			return
	# Graybox runners and looping clips have no animation_finished event.
	_remaining -= delta
	if _remaining <= 0.0:
		end_mantle()


func _on_animation_finished(clip: StringName) -> void:
	if clip == MANTLE:
		end_mantle()


func end_mantle() -> void:
	if not is_mantling:
		return
	is_mantling = false
	set_process(false)
	var player := _playing
	_playing = null
	if is_instance_valid(player):
		player.animation_finished.disconnect(_on_animation_finished)
		if player.assigned_animation == MANTLE:
			if _previous != &"" and _previous != MANTLE and player.has_animation(_previous):
				player.play(_previous, maxf(blend_time, 0.0))
			else:
				player.stop()
	mantle_ended.emit()
