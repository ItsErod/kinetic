extends Node3D

@export var idle_animation = "idle"
@export var run_animation = "run"
@export var jump_animation = "jump"
@export var wallrun_animation = "wallrun"

signal state_changed(new_state: String)

var current_state: String = ""

func _ready() -> void:
	set_process(true)
	current_state = idle_animation
	emit_signal("state_changed", current_state)

func _process(delta: float) -> void:
	# Placeholder for state transitions logic
	pass

func change_state(new_state: String) -> void:
	if new_state != current_state:
		current_state = new_state
		emit_signal("state_changed", current_state)

func get_current_state() -> String:
	return current_state
