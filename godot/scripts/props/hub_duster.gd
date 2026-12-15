## This script manages the initialization of a 3D static body with a model and color.
extends StaticBody3D

## Holds the scene reference for the model to be instantiated.
@export var model: PackedScene
## Stores the color used to override the material's albedo color.
@export var color: Color = Color(1.0, 1.0, 1.0)

## Initializes the node by instantiating the model and setting up its group membership and material.
func _ready() -> void:
	if model != null:
		var instance := model.instantiate()
		add_child(instance)
	
	if has_method("add_to_group"):
		add_to_group("hub_dusters")
	
	if has_node("MeshInstance3D"):
		var mesh_instance := $MeshInstance3D
		if "material_override" in mesh_instance:
			mesh_instance.material_override.albedo_color = color
