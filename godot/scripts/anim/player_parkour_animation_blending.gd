extends Node3D

@export var walk_to_run_blend_time: float = 0.2
@export var run_to_jump_blend_time: float = 0.3
@export var jump_to_land_blend_time: float = 0.4

signal animation_blend_started(name: String)
signal animation_blend_ended(name: String)

var current_animation: String = ""
var blend_timer: Timer

func _ready() -> void:
	add_to_group("parkour_animation")
	blend_timer = Timer.new()
	blend_timer.one_shot = true
	blend_timer.connect("timeout", Callable(_on_blend_timeout))
	add_child(blend_timer)

func start_blend(new_animation: String) -> void:
	if current_animation == new_animation:
		return
	
	animation_blend_started.emit(current_animation)
	current_animation = new_animation
	blend_timer.start(get_blend_time_for_transition(current_animation))

func get_blend_time_for_transition(next_animation: String) -> float:
	match [current_animation, next_animation]:
		["walk", "run"]:
			return walk_to_run_blend_time
		["run", "jump"]:
			return run_to_jump_blend_time
		["jump", "land"]:
			return jump_to_land_blend_time
		_:
			return 0.0

func _on_blend_timeout() -> void:
	animation_blend_ended.emit(current_animation)
