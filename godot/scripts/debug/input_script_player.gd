extends Node

@export var playback_speed: float = 1.0
signal finished

var steps: Array[Dictionary] = []
var current_step_index: int = 0
var start_time: float = 0.0
var playing: bool = false

func _ready() -> void:
	pass

func load_steps(new_steps: Array) -> void:
	steps = new_steps.duplicate()
	current_step_index = 0
	start_time = Time.get_ticks_msec()

func start() -> void:
	if not playing:
		playing = true
		start_time = Time.get_ticks_msec()

func stop() -> void:
	if playing:
		playing = false
		for step in steps:
			if step.pressed and InputMap.has_action(step.action):
				Input.action_release(step.action)

func is_finished() -> bool:
	return not playing and current_step_index >= steps.size()

func _process(delta: float) -> void:
	if not playing:
		return

	var elapsed_time := (Time.get_ticks_msec() - start_time) / 1000.0 * playback_speed

	while current_step_index < steps.size():
		var step := steps[current_step_index]
		if step.t > elapsed_time:
			break

		if InputMap.has_action(step.action):
			if step.pressed:
				Input.action_press(step.action)
			else:
				Input.action_release(step.action)

		current_step_index += 1

	if current_step_index >= steps.size():
		playing = false
		emit_signal("finished")
