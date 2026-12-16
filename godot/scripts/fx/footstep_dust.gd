extends Node3D

@export var dust_effect_scene: PackedScene
@export var dust_duration: float = 1.0
@export var dust_scale_min: Vector3 = Vector3(0.5, 0.5, 0.5)
@export var dust_scale_max: Vector3 = Vector3(1.0, 1.0, 1.0)

func _ready() -> void:
	pass

func create_footstep_dust(position: Vector3) -> void:
	if dust_effect_scene.is_valid():
		var dust_instance := dust_effect_scene.instantiate()
		dust_instance.position = position
		dust_instance.scale = dust_scale_min.lerp(dust_scale_max, randf())
		add_child(dust_instance)
		
		await get_tree().create_timer(dust_duration).timeout
		dust_instance.queue_free()

func _on_player_walked(position: Vector3) -> void:
	create_footstep_dust(position)
