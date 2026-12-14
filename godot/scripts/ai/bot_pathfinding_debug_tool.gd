## Attach as a child of the scene root; it draws a debug grid and bot paths.
extends Node3D

@export var grid_size: int = 16
@export var cell_size: float = 2.0
@export var show_grid: bool = true
@export var show_paths: bool = true
@export var grid_color: Color = Color(0.25, 0.55, 1.0, 0.35)
@export var path_color: Color = Color(1.0, 0.25, 0.2, 0.9)

var _grid_mesh: MeshInstance3D
var _path_mesh: MeshInstance3D
var _paths: Array = []

func _ready() -> void:
	add_to_group("ai")
	_grid_mesh = MeshInstance3D.new()
	_grid_mesh.mesh = _build_grid_mesh()
	add_child(_grid_mesh)
	_path_mesh = MeshInstance3D.new()
	add_child(_path_mesh)
	_update_paths()

func _process(_delta: float) -> void:
	_update_paths()

func _build_grid_mesh() -> Mesh:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var half: float = grid_size * cell_size * 0.5
	for i in range(grid_size + 1):
		var t: float = -half + i * cell_size
		im.surface_add_vertex(Vector3(t, 0.01, -half))
		im.surface_add_vertex(Vector3(t, 0.01, half))
		im.surface_add_vertex(Vector3(-half, 0.01, t))
		im.surface_add_vertex(Vector3(half, 0.01, t))
	im.surface_end()
	return im

func _update_paths() -> void:
	var bots := get_tree().get_nodes_in_group("bots")
	var pts: Array = []
	for b in bots:
		if b is Node3D and "path" in b:
			var p: Variant = b.path
			if p is Array:
				for wp in p:
					if wp is Vector3:
						pts.append(wp)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(pts.size() - 1):
		im.surface_add_vertex(pts[i])
		im.surface_add_vertex(pts[i + 1])
	im.surface_end()
	_path_mesh.mesh = im
	_grid_mesh.visible = show_grid
	_path_mesh.visible = show_paths
