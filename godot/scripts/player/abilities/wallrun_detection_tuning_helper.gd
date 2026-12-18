## This script detects wall runs and updates parameters based on proximity to walls.
extends Node3D

## Threshold for detecting close proximity to a wall.
@export var detection_threshold: float = 0.5
## Maximum distance to check for walls from the player character.
@export var max_distance: float = 10.0

## Signal emitted when parameters are updated.
signal parameters_updated

## Reference to the player character node in the scene.
@onready var player_character: CharacterBody3D = $PlayerCharacter

## Called when the node is added to the scene tree.
func _ready() -> void:
	if not has_node("PlayerCharacter"):
		push_error("WallrunDetectionTuningHelper: PlayerCharacter node not found.")
		return
	
	player_character.connect("wallrun_detected", Callable(_on_wallrun_detected))

## Handles the event when a wall run is detected by the player character.
func _on_wallrun_detected(wall_normal: Vector3) -> void:
	var distance_to_wall = player_character.global_transform.origin.distance_to(player_character.global_transform.origin + wall_normal * max_distance)
	
	if distance_to_wall < detection_threshold:
		emit_signal("parameters_updated")
