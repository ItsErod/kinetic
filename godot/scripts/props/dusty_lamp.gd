extends StaticBody3D

@onready var light_node: Light3D = $Pivot/Light
@onready var mesh_instance: MeshInstance3D = $Mesh

func _ready():
	# Ensure input actions are registered
	if not InputMap.has_action("tablet"):
		InputMap.add_action("tablet")
	
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_TAB
	if not InputMap.action_has_event("tablet", ev):
		InputMap.action_add_event("tablet", ev)
	
	# Connect the input action to the callback
	get_tree().connect("input_action_pressed", Callable(self, "_on_tablet_pressed"))
	
	# Set up the light properties
	light_node.light_color = Color(1.0, 0.95, 0.8)
	light_node.light_energy = 1.5

func _on_tablet_pressed(action: String, pressed: bool):
	if action == "tablet" and pressed:
		emit_signal("interact")

signal interact
