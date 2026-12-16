## This script manages player movement tracking and determines if the player is stuck.
extends RefCounted

## The maximum time window for considering player movement.
const WINDOW: float = 3.0
## The minimum distance required to consider a move significant.
const MIN_MOVE: float = 0.5

## Stores the positions of the player over time.
var _positions: Array[Vector3] = []
## Records the last time input was held.
var _last_input_time: float = 0.0

## Updates the player's position and checks if they are stuck.
func update(delta: float, pos: Vector3, input_held: bool) -> bool:
	if input_held:
		_last_input_time = Time.get_ticks_msec()
		_positions.append(pos)
		
		while _positions.size() > 1 and _positions[-1].distance_to(_positions[0]) >= MIN_MOVE:
			_positions.pop_front()
		
		if _positions.size() > 1 and _positions[-1].distance_to(_positions[0]) < MIN_MOVE:
			return true
	
	if not input_held or (Time.get_ticks_msec() - _last_input_time) / 1000.0 > WINDOW:
		reset()
	
	return false

## Resets the stored positions and last input time.
func reset():
	_positions.clear()
	_last_input_time = 0.0

## Calculates how long the player has been stuck based on input and position data.
func stuck_seconds() -> float:
	var current_time = Time.get_ticks_msec()
	if _positions.size() <= 1 or not Input.is_action_pressed("move_forward") and not Input.is_action_pressed("move_back") and not Input.is_action_pressed("move_left") and not Input.is_action_pressed("move_right"):
		return 0.0
	return (current_time - _last_input_time) / 1000.0
