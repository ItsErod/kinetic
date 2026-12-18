## Autoload or child of the player CharacterBody3D. Renders a movement trail.
extends Node3D

signal trail_started
signal trail_stopped

@export var trail_color: Color = Color(1.0, 0.25, 0.2)
@export var trail_width: float = 0.15
@export var max_points: int = 64

var _points: Array[Vector3] = []
var _mesh: MeshInstance3D
var _last_pos: Vector3
var _active: bool = false

func _ready() -> void:
	add_to_group("trail_render")
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _build_mesh()
	add_child(_mesh)
	_last_pos = global_position
	trail_started.connect(_on_started)
	trail_stopped.connect(_on_stopped)

func _process(_delta: float) -> void:
	if not _active:
		return
	var pos: Vector3 = global_position
	if pos.distance_to(_last_pos) > 0.05:
		_points.append(pos)
		if _points.size() > max_points:
			_points.remove_at(0)
		_last_pos = pos
		_mesh.mesh = _build_mesh()

func start_trail() -> void:
	_points.clear()
	_last_pos = global_position
	_active = true
	trail_started.emit()

func stop_trail() -> void:
	_active = false
	_points.clear()
	_mesh.mesh = _build_mesh()
	trail_stopped.emit()

func _on_started() -> void:
	pass

func _on_stopped() -> void:
	pass

func _build_mesh() -> Mesh:
	var mesh := ArrayMesh.new()
	var verts: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	var n: int = _points.size()
	if n < 2:
		return mesh
	for i in range(n):
		var c: Color = trail_color
		c.a = 1.0 - (float(i) / float(max(n - 1, 1))) * 0.8
		verts.append(_points[i])
		colors.append(c)
	for i in range(n - 1):
		var a: int = i * 2
		var b: int = i * 2 + 1
		var c: int = (i + 1) * 2
		var d: int = (i + 1) * 2 + 1
		indices.append_array([a, b, c, b, d, c])
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.WHITE
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var arr: Array = [
		PrimitiveMesh.ARRAY_VERTEX, verts,
		PrimitiveMesh.ARRAY_COLOR, colors,
	]
	mesh.add_surface_from_arrays(PrimitiveMesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, mat)
	return mesh
