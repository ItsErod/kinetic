## Autoload this script as 'Carbine'

extends Node3D

@export var mesh: MeshInstance3D
@export var material: StandardMaterial3D

signal fire_signal
signal reload_signal

func _ready() -> void:
	if not has_node("mesh"):
		var mesh_instance = MeshInstance3D.new()
		add_child(mesh_instance)
		mesh_instance.name = "mesh"
	
	if mesh:
		$mesh.mesh = mesh
		if material:
			$mesh.material_override = material
	
	add_to_group("player_weapon")
	
	# Connect signals if the game_events node exists
	var game_events = get_tree().get_first_node_in_group("game_events")
	if game_events:
		if game_events.has_method("_on_carbine_fire"):
			self.connect("fire_signal", Callable(game_events, "_on_carbine_fire"))
		if game_events.has_method("_on_carbine_reload"):
			self.connect("reload_signal", Callable(game_events, "_on_carbine_reload"))

func _input(event: InputEvent) -> void:
	if event is InputEventAction:
		match event.action:
			"fire":
				emit_signal("fire_signal")
			"reload":
				emit_signal("reload_signal")
