## This script manages footstep dust effects in a 3D environment.
extends Node3D

## Holds the scene for the dust effect particle system.
@export var dust_effect_scene: PackedScene
## Duration of the dust effect before it is removed.
@export var dust_duration: float = 1.0
## Minimum scale for the dust effect particles.
@export var dust_scale_min: Vector3 = Vector3(0.5, 0.5, 0.5)
## Maximum scale for the dust effect particles.
@export var dust_scale_max: Vector3 = Vector3(1.0, 1.0, 1.0)

## Called when the node enters the scene tree.
func _ready() -> void:
	pass

## Creates and manages the visual effect of footstep dust at a given position.
func create_footstep_dust(position: Vector3) -> void:
	if dust_effect_scene.is_valid():
		var dust_instance := dust_effect_scene.instantiate()
		dust_instance.position = position
		dust_instance.scale = dust_scale_min.lerp(dust_scale_max, randf())
		add_child(dust_instance)
		
		await get_tree().create_timer(dust_duration).timeout
		dust_instance.queue_free()

## Handles player movement events to trigger footstep dust creation.
func _on_player_walked(position: Vector3) -> void:
	create_footstep_dust(position)
