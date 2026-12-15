## This script manages character animations and state transitions in a 3D game.
extends Node3D

## Holds the name of the idle animation clip.
@export var idle_animation = "idle"
## Holds the name of the run animation clip.
@export var run_animation = "run"
## Holds the name of the jump animation clip.
@export var jump_animation = "jump"
## Holds the name of the wallrun animation clip.
@export var wallrun_animation = "wallrun"

## Emitted when the character's state changes.
signal state_changed(new_state: String)

## Stores the current animation state of the character.
var current_state: String = ""

## Initializes the node, sets up processing, and starts with the idle state.
func _ready() -> void:
	set_process(true)
	current_state = idle_animation
	emit_signal("state_changed", current_state)

func _process(delta: float) -> void:
	# Placeholder for state transitions logic
	pass

## Changes the character's state if it differs from the current one.
func change_state(new_state: String) -> void:
	if new_state != current_state:
		current_state = new_state
		emit_signal("state_changed", current_state)

## Returns the current animation state of the character.
func get_current_state() -> String:
	return current_state
