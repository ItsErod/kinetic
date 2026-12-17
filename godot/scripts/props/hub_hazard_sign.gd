## Autoload this script as HubHazardSign in the project settings.

extends StaticBody3D

@export var model: PackedScene
@export var sign_position: Vector3 = Vector3.ZERO

func _ready() -> void:
	if model.is_valid():
		var sign_instance := model.instantiate()
		add_child(sign_instance)
		sign_instance.global_transform.origin = sign_position
	else:
		print("Invalid model assigned to HubHazardSign.")

func _on_collision_enter(node: Node) -> void:
	if node.has_method("apply_damage"):
		node.apply_damage(10)
