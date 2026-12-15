extends StaticBody3D

@export var model: PackedScene
@export var color: Color = Color(1.0, 1.0, 1.0)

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
