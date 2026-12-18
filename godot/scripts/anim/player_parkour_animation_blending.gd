## This script manages animation blending transitions in a parkour game.
extends Node3D

## The time taken to blend from walking to running.
@export var walk_to_run_blend_time: float = 0.2
## The time taken to blend from running to jumping.
@export var run_to_jump_blend_time: float = 0.3
## The time taken to blend from jumping to landing.
@export var jump_to_land_blend_time: float = 0.4

## Emitted when an animation blend starts.
signal animation_blend_started(name: String)
## Emitted when an animation blend ends.
signal animation_blend_ended(name: String)

## Holds the name of the current animation being played.
var current_animation: String = ""
## Timer used for managing animation blend durations.
var blend_timer: Timer

## Initializes the node and sets up the blend timer.
func _ready() -> void:
	add_to_group("parkour_animation")
	blend_timer = Timer.new()
	blend_timer.one_shot = true
	blend_timer.connect("timeout", Callable(_on_blend_timeout))
	add_child(blend_timer)

## Starts the blend process to transition to a new animation.
func start_blend(new_animation: String) -> void:
	# Checks if the requested new animation is already playing to avoid redundant blending.
	if current_animation == new_animation:
		return
	
	animation_blend_started.emit(current_animation)
	current_animation = new_animation
	blend_timer.start(get_blend_time_for_transition(current_animation))

## Calculates the blend time required for transitioning between animations.
func get_blend_time_for_transition(next_animation: String) -> float:
	# Uses pattern matching to determine the correct blend time between two animations.
	match [current_animation, next_animation]:
		["walk", "run"]:
			return walk_to_run_blend_time
		["run", "jump"]:
			return run_to_jump_blend_time
		["jump", "land"]:
			return jump_to_land_blend_time
		_:
			return 0.0

## Called when the blend timer times out, indicating the end of an animation blend.
func _on_blend_timeout() -> void:
	animation_blend_ended.emit(current_animation)
