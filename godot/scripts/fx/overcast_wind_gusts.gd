## OvercastWindGusts.gd - Loaded from main.gd PARTS. Builds dust and paper scraps drifting in gusts.

extends Node3D

@export var wind_gust_strength: float = 0.0
var gust_timer: Timer

func _ready():
	if not InputMap.has_action("wind_gust"):
		var ev := InputEventAction.new()
		ev.action = "wind_gust"
		InputMap.add_action("wind_gust")
		var key_event := InputEventKey.new()
		key_event.physical_keycode = KEY_F5
		InputMap.action_add_event("wind_gust", key_event)

	gust_timer = Timer.new()
	add_child(gust_timer)
	gust_timer.wait_time = randf() * 6 + 6
	gust_timer.one_shot = true
	gust_timer.timeout.connect(_on_gust_timeout)
	gust_timer.start()

	var anchor = get_tree().get_first_node_in_group("hub_yard_anchor")
	if anchor:
		position = anchor.global_transform.origin
	else:
		position = Vector3(0, 0, 70)

	var multimesh = MultiMesh.new()
	multimesh.mesh_instance_count = 40

	var mesh_instance = MeshInstance3D.new()
	add_child(mesh_instance)
	mesh_instance.mesh = create_dust_mesh()

	for i in range(40):
		var transform = Transform3D()
		transform.origin = Vector3(randf() - 0.5, randf() * 0.1, randf() - 0.5)
		multimesh.instance_set_transform(i, transform)

func _on_gust_timeout():
	wind_gust_strength = randf()
	gust_timer.wait_time = randf() * 6 + 6
	gust_timer.start()

func get_gust() -> float:
	return wind_gust_strength

func create_dust_mesh() -> Mesh:
	var mesh = ArrayMesh.new()
	var surface_tool = SurfaceTool.new()

	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(40):
		var color = Color(randf() * 0.5 + 0.2, randf() * 0.3 + 0.1, randf() * 0.2)
		surface_tool.add_color(color)
		surface_tool.add_vertex(Vector3(randf() - 0.5, randf() * 0.1, randf() - 0.5))
		surface_tool.add_vertex(Vector3(randf() - 0.5, randf() * 0.1, randf() - 0.5))
		surface_tool.add_vertex(Vector3(randf() - 0.5, randf() * 0.1, randf() - 0.5))
	surface_tool.commit(mesh)

	return mesh
