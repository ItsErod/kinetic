extends Node3D

@export var detection_threshold: float = 0.5
@export var max_distance: float = 10.0

signal parameters_updated

@onready var player_character: CharacterBody3D = $PlayerCharacter

func _ready() -> void:
	if not has_node("PlayerCharacter"):
		push_error("WallrunDetectionTuningHelper: PlayerCharacter node not found.")
		return
	
	player_character.connect("wallrun_detected", Callable(_on_wallrun_detected))

func _on_wallrun_detected(wall_normal: Vector3) -> void:
	var distance_to_wall = player_character.global_transform.origin.distance_to(player_character.global_transform.origin + wall_normal * max_distance)
	
	if distance_to_wall < detection_threshold:
		emit_signal("parameters_updated")
