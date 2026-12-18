extends Node3D

## Player Animation State Machine Tuning Script
## This script allows for the tuning of various parameters related to the player's animation state machine.
## It includes exported variables for transition times, blend spaces, and state weights, as well as signals for state changes.

# Define signals for state changes
## Emitted when the player's state changes.
signal state_changed(new_state: String)

# Exported variables for animation state settings
@export_group("Animation State Settings")

## Transition time from walking to running.
@export var walk_to_run_transition_time: float = 0.2
## Transition time from running to walking.
@export var run_to_walk_transition_time: float = 0.2
## Transition time from idle to walking.
@export var idle_to_walk_transition_time: float = 0.5
## Transition time from walking to idle.
@export var walk_to_idle_transition_time: float = 0.5
## Blend space for jump animations.
@export var jump_blend_space: PackedVector3Array = PackedVector3Array()
## Weight for crouched state.
@export var crouch_weight: float = 0.7
## Weight for prone state.
@export var prone_weight: float = 0.5

# Internal variables
## Current state of the player.
var current_state: String = "Idle"

## Initializes the animation state machine.
func _ready() -> void:
	# Initialize the animation state machine with default settings
	print("Player Anim State Machine Tuning Ready")

## Sets a new state for the player.
func set_state(new_state: String) -> void:
	# Checks if the new state is different from the current state before changing it.
	if new_state != current_state:
		current_state = new_state
		emit_signal("state_changed", new_state)
		print("State changed to:", new_state)

## Returns the current state of the player.
func get_current_state() -> String:
	return current_state

## Updates animation parameters based on the current state.
func update_animation_parameters(anim_player: AnimationPlayer) -> void:
	if anim_player == null:
		return
	
	# Update blend space parameters based on current state
	match current_state:
		"Run":
			anim_player.blend_space_set_value("JumpBlendSpace", jump_blend_space[1])
		"Crouch":
			anim_player.state_machine_travel("Crouch")
			anim_player.travel_speed = crouch_weight
		"Prone":
			anim_player.state_machine_travel("Prone")
			anim_player.travel_speed = prone_weight
		_:
			pass

# Example usage of the script
## Processes input to change player state.
func _process(delta: float) -> void:
	# This is just an example, replace with actual game logic
	if Input.is_action_pressed("move_forward"):
		set_state("Run")
	elif Input.is_action_pressed("crouch"):
		set_state("Crouch")
	else:
		set_state("Idle")
