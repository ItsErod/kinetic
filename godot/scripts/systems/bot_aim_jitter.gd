## This script calculates aiming errors and reaction times based on skill, distance, and movement.
extends RefCounted

## Base degrees of error in aiming before applying skill or other factors.
@export var base_error_degrees: float = 3.0
## Factor by which error increases with distance.
@export var max_distance_factor: float = 0.05
## Multiplier for error when the target is moving.
@export var moving_multiplier: float = 2.0
## Minimum possible reaction time.
@export var min_reaction_time: float = 0.15
## Maximum possible reaction time.
@export var max_reaction_time: float = 0.6

## Random number generator instance used for calculations.
var rng := RandomNumberGenerator.new()

## Initializes the random number generator with an optional seed.
func _init(seed: int = 0):
	set_seed(seed)

## Sets the seed for the random number generator.
func set_seed(seed: int):
	rng.seed = seed

## Calculates the aiming error vector based on skill, distance, and whether the target is moving.
func aim_error(skill: float, distance: float, moving: bool) -> Vector2:
	var error = base_error_degrees * (1.0 - skill)
	error += distance * max_distance_factor
	if moving:
		error *= moving_multiplier
	
	var x_error = rng.randf_range(-error, error)
	var y_error = rng.randf_range(-error, error)
	return Vector2(x_error, y_error)

## Determines the reaction time for a player based on their skill level.
func reaction_time(skill: float) -> float:
	var time = rng.randf_range(min_reaction_time, max_reaction_time)
	time -= skill * (max_reaction_time - min_reaction_time)
	return clamp(time, min_reaction_time, max_reaction_time)
