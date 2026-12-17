## Autoload this script as RackProp in the project settings.

extends StaticBody3D

@export var rack_model: PackedScene
@export var rack_color: Color = Color(1.0, 1.0, 1.0)

func _ready() -> void:
	if rack_model.is_valid():
		var instance = rack_model.instantiate()
		add_child(instance)
		
		if instance.has_method("set_color"):
			instance.set_color(rack_color)
	
	add_to_group("hub_props")
