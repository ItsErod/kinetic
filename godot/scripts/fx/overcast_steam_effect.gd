## Autoload this script as OvercastSteamEffect in the project settings.

extends Node3D

@export var steam_material_path: String = "res://materials/steam_material.tres"
@onready var steam_material := ResourceLoader.load(steam_material_path) as ShaderMaterial

func _ready() -> void:
	if steam_material == null:
		print("Steam material not found at path: ", steam_material_path)
		return

	var hub_nodes = get_tree().get_nodes_in_group("hub")
	for node in hub_nodes:
		if node.has_method("_add_steam_effect"):
			node._add_steam_effect(steam_material)

func _add_steam_effect(material: ShaderMaterial) -> void:
	var steam_mesh = MeshInstance3D.new()
	steam_mesh.mesh = generate_steam_mesh()
	steam_mesh.material_override = material
	add_child(steam_mesh)

func generate_steam_mesh() -> Mesh:
	var mesh = ArrayMesh.new()
	var surface_tool = SurfaceTool.new()

	surface_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface_tool.add_color(Color(1, 1, 1, 0.5))
	surface_tool.add_uv(Vector2(0, 0))
	surface_tool.add_vertex(Vector3(-1, -1, 0))

	surface_tool.add_color(Color(1, 1, 1, 0.5))
	surface_tool.add_uv(Vector2(1, 0))
	surface_tool.add_vertex(Vector3(1, -1, 0))

	surface_tool.add_color(Color(1, 1, 1, 0.5))
	surface_tool.add_uv(Vector2(0.5, 1))
	surface_tool.add_vertex(Vector3(0, 1, 0))

	surface_tool.index_as_triangles()
	surface_tool.commit(mesh)
	return mesh
