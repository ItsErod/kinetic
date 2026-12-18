## Autoload this script as HubVentFanSpin in the project settings.

extends Node3D

@export var fan_model: MeshInstance3D
@export var fan_speed: float = 100.0

func _ready():
	if not fan_model:
		return
	add_to_group("hub_effects")
	fan_model.rotation_degrees.y = 0.0

func _process(delta: float) -> void:
	if fan_model:
		fan_model.rotation_degrees.y += fan_speed * delta
