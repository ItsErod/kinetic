## Autoload this script in the project settings under "autoload" with name "RustyBarrels".

extends Node3D

@export var number_of_barrels: int = 5
@export var distance_between_barrels: float = 2.0

func _ready() -> void:
	# Ensure input actions are registered
	if not InputMap.has_action("move_forward"):
		InputMap.add_action("move_forward")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_W
		InputMap.action_add_event("move_forward", ev)
	
	if not InputMap.has_action("move_back"):
		InputMap.add_action("move_back")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_S
		InputMap.action_add_event("move_back", ev)
	
	if not InputMap.has_action("move_left"):
		InputMap.add_action("move_left")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_A
		InputMap.action_add_event("move_left", ev)
	
	if not InputMap.has_action("move_right"):
		InputMap.add_action("move_right")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_D
		InputMap.action_add_event("move_right", ev)
	
	if not InputMap.has_action("jump"):
		InputMap.add_action("jump")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_SPACE
		InputMap.action_add_event("jump", ev)
	
	if not InputMap.has_action("crouch"):
		InputMap.add_action("crouch")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_CTRL
		InputMap.action_add_event("crouch", ev)
	
	if not InputMap.has_action("walk"):
		InputMap.add_action("walk")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_ALT
		InputMap.action_add_event("walk", ev)
	
	if not InputMap.has_action("reload"):
		InputMap.add_action("reload")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_R
		InputMap.action_add_event("reload", ev)
	
	if not InputMap.has_action("tablet"):
		InputMap.add_action("tablet")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_TAB
		InputMap.action_add_event("tablet", ev)
	
	if not InputMap.has_action("psx_toggle"):
		InputMap.add_action("psx_toggle")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F7
		InputMap.action_add_event("psx_toggle", ev)
	
	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire", ev)
	
	if not InputMap.has_action("aim"):
		InputMap.add_action("aim")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("aim", ev)
	
	# Create barrels and extinguishers
	for i in range(number_of_barrels):
		var barrel = _create_barrel(i)
		add_child(barrel)
		
		var extinguisher = _create_extinguisher()
		extinguisher.global_transform.origin = barrel.global_transform.origin + Vector3(distance_between_barrels * i, 0, 1.5)
		add_child(extinguisher)

func _create_barrel(index: int) -> Node3D:
	var barrel = Node3D.new()
	barrel.name = "Barrel_" + str(index)
	
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = _load_mesh("res://meshes/barrel.obj")
	barrel.add_child(mesh_instance)
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.5, 0.2, 0.1)
	mesh_instance.material_override = material
	
	return barrel

func _create_extinguisher() -> Node3D:
	var extinguisher = Node3D.new()
	extinguisher.name = "Extinguisher"
	
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = _load_mesh("res://meshes/extinguisher.obj")
	extinguisher.add_child(mesh_instance)
	
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(0.8, 0.8, 0.8)
	mesh_instance.material_override = material
	
	return extinguisher

func _load_mesh(path: String) -> Mesh:
	var file_access = FileAccess.open(path, FileAccess.READ)
	if file_access == null:
		print("Failed to open mesh file: " + path)
		return null
	
	var mesh = Mesh.new()
	if not mesh.load(path):
		print("Failed to load mesh: " + path)
		return null
	
	file_access.close()
	
	return mesh
