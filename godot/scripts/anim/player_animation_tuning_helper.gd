extends Node3D

## Player Animation Tuning Helper
## A helper script for tuning player animations. Contains exported variables for adjusting animation parameters.
## Groups animations by type (e.g., movement, combat). Includes methods for applying and resetting tuning settings.

@export var walk_speed: float = 6.0
## Holds the run speed value for the player character.
@export var run_speed: float = 12.0
## Holds the jump height value for the player character.
@export var jump_height: float = 5.0
## Holds the crouch speed value for the player character.
@export var crouch_speed: float = 3.0

## References the player CharacterBody3D node in the scene.
@onready var player: CharacterBody3D = $Player

## Initializes the script, checks for the player node, connects signals, and applies initial tuning settings.
func _ready() -> void:
	# Checks if the player node is missing and logs an error if so.
	if player == null:
		push_error("KINETIC: Player node not found.")
		return
	
	# Connect signals if needed
	if player.has_method("animation_finished"):
		player.animation_finished.connect(_on_animation_finished)
	
	apply_tuning()

## Applies the current tuning settings to the player character by setting various parameters.
func apply_tuning() -> void:
	# Checks if the player has the method "set_walk_speed" before setting it.
	if player.has_method("set_walk_speed"):
		player.set_walk_speed(walk_speed)
	# Checks if the player has the method "set_run_speed" before setting it.
	if player.has_method("set_run_speed"):
		player.set_run_speed(run_speed)
	# Checks if the player has the method "set_jump_height" before setting it.
	if player.has_method("set_jump_height"):
		player.set_jump_height(jump_height)
	# Checks if the player has the method "set_crouch_speed" before setting it.
	if player.has_method("set_crouch_speed"):
		player.set_crouch_speed(crouch_speed)

## Resets all animation tuning settings to their default values and reapplies them.
func reset_tuning() -> void:
	walk_speed = 6.0
	run_speed = 12.0
	jump_height = 5.0
	crouch_speed = 3.0
	apply_tuning()

## Handles the `animation_finished` signal, printing the name of the finished animation.
func _on_animation_finished(animation_name: StringName) -> void:
	print("Animation finished: ", animation_name)
