## Autoload this script in project settings under "bot_aim_model_visualizer".

extends Node3D

@onready var bot_nodes: Array = []
@onready var aim_lines: Array = []

func _ready() -> void:
	# Register input actions if not already registered
	if not InputMap.has_action("bot_aim_toggle"):
		InputMap.add_action("bot_aim_toggle")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F5
	if not InputMap.action_has_event("bot_aim_toggle", ev):
		InputMap.action_add_event("bot_aim_toggle", ev)
	
	# Find all bot nodes in the scene
	bot_nodes = get_tree().get_nodes_in_group("bots")
	
	# Create aim line meshes for each bot
	for bot in bot_nodes:
		var aim_line = create_aim_line()
		add_child(aim_line)
		aim_lines.append(aim_line)

func _process(delta: float) -> void:
	for i in range(bot_nodes.size()):
		var bot = bot_nodes[i]
		if bot.is_in_group("bots"):
			update_aim_line(bot, aim_lines[i])

func create_aim_line() -> MeshInstance3D:
	var line_mesh = MeshInstance3D.new()
	var array_mesh = ArrayMesh.new()
	line_mesh.mesh = array_mesh
	
	var points: PackedVector3Array = []
	points.append(Vector3.ZERO)
	points.append(Vector3(0, 0, 1))
	
	var array = SurfaceTool.new()
	array.begin(Mesh.PRIMITIVE_LINES)
	for point in points:
		array.add_vertex(point)
	array.commit(array_mesh)
	
	return line_mesh

func update_aim_line(bot: CharacterBody3D, aim_line: MeshInstance3D) -> void:
	if bot.has_method("get_aim_direction"):
		var aim_dir = bot.get_aim_direction()
		aim_line.transform.basis.z = aim_dir.normalized()
