extends RefCounted

@export var base_error_degrees: float = 3.0
@export var max_distance_factor: float = 0.05
@export var moving_multiplier: float = 2.0
@export var min_reaction_time: float = 0.15
@export var max_reaction_time: float = 0.6

var rng := RandomNumberGenerator.new()

func _init(seed: int = 0):
	set_seed(seed)

func set_seed(seed: int):
	rng.seed = seed

func aim_error(skill: float, distance: float, moving: bool) -> Vector2:
	var error = base_error_degrees * (1.0 - skill)
	error += distance * max_distance_factor
	if moving:
		error *= moving_multiplier
	
	var x_error = rng.randf_range(-error, error)
	var y_error = rng.randf_range(-error, error)
	return Vector2(x_error, y_error)

func reaction_time(skill: float) -> float:
	var time = rng.randf_range(min_reaction_time, max_reaction_time)
	time -= skill * (max_reaction_time - min_reaction_time)
	return clamp(time, min_reaction_time, max_reaction_time)
