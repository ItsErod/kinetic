extends StaticBody3D

@export var lamp_model: PackedScene
@export var lamp_color: Color = Color(1.0, 1.0, 1.0)

func _ready() -> void:
	if lamp_model.is_valid():
		var instance = lamp_model.instantiate()
		add_child(instance)
		
		if instance.has_method("set_color"):
			instance.set_color(lamp_color)

	# Add to group without using group_add
	var scene_root = get_tree().root
	if scene_root.has_node("hub_props"):
		var hub_group = scene_root.get_node("hub_props")
		if hub_group is Node:
			hub_group.add_child(self)
	else:
		var new_hub_group = Node.new()
		new_hub_group.name = "hub_props"
		get_tree().root.add_child(new_hub_group)
		new_hub_group.add_child(self)
