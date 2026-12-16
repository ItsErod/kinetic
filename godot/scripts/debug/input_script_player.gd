## A script for managing a sequence of input actions with timing.
extends Node

## Playback speed multiplier for the sequence.
@export var playback_speed: float = 1.0
signal finished

## Array to hold the steps of the sequence.
var steps: Array[Dictionary] = []
## Index of the current step in the sequence.
var current_step_index: int = 0
## Timestamp when the sequence started playing.
var start_time: float = 0.0
## Flag indicating if the sequence is currently playing.
var playing: bool = false

func _ready() -> void:
	pass

## Loads new steps into the sequence.
func load_steps(new_steps: Array) -> void:
	steps = new_steps.duplicate()
	current_step_index = 0
	start_time = Time.get_ticks_msec()

## Starts playing the sequence.
func start() -> void:
	# Updates the start time only if the sequence is not already playing.
	if not playing:
		playing = true
		start_time = Time.get_ticks_msec()

## Stops playing the sequence and releases any held inputs.
func stop() -> void:
	if playing:
		playing = false
		for step in steps:
			if step.pressed and InputMap.has_action(step.action):
				Input.action_release(step.action)

## Checks if the sequence has finished playing all steps.
func is_finished() -> bool:
	return not playing and current_step_index >= steps.size()

func _process(delta: float) -> void:
	if not playing:
		return

	# Calculates the elapsed time adjusted by playback speed.
	var elapsed_time := (Time.get_ticks_msec() - start_time) / 1000.0 * playback_speed

	# Iterates through each step in the sequence.
	while current_step_index < steps.size():
		var step := steps[current_step_index]
		# Breaks the loop if the current step's time hasn't arrived yet.
		if step.t > elapsed_time:
			break

		if InputMap.has_action(step.action):
			# Checks if the action exists in the InputMap before processing.
			if step.pressed:
				Input.action_press(step.action)
			else:
				Input.action_release(step.action)

		current_step_index += 1

	# Stops the sequence if all steps have been processed.
	if current_step_index >= steps.size():
		playing = false
		emit_signal("finished")
