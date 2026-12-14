## Wire as a child of the player CharacterBody3D (group "player") or add to a debug group.
extends Node3D

@export var trail_color: Color = Color(1.0, 0.25, 0.2)
@export var trail_width: float = 0.05
@export var trail_length: int = 60
@export var trail_enabled: bool = true

signal trail_enabled_changed(enabled: bool)

var _points: Array[Vector3] = []
var _mesh: ArrayMesh
var _last_pos: Vector3
var _last_time: float = 0.0
var _min_interval: float = 0.05

func _ready() -> void:
	_mesh = ArrayMesh.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	add_child(mi)
	_last_pos = global_position
	_last_time = Time.get_ticks_msec() / 1000.0
	_rebuild_mesh()

func _process(delta: float) -> void:
	if not trail_enabled:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_time < _min_interval:
		return
	_last_time = now
	var pos := global_position
	if pos.distance_to(_last_pos) < 0.01:
		return
	_points.append(pos)
	if _points.size() > trail_length:
		_points.remove_at(0)
	_last_pos = pos
	_rebuild_mesh()

func _rebuild_mesh() -> void:
	if _points.size() < 2:
		_mesh.clear_surfaces()
		return
	var verts: Array[Vector3] = []
	var colors: Array[Color] = []
	var indices: Array[int] = []
	var n := _points.size()
	for i in range(n):
		verts.append(_points[i])
		var t: float = float(i) / float(n - 1)
		var c := trail_color
		c.a = t
		colors.append(c)
	for i in range(n - 1):
		indices.append(i)
		indices.append(i + 1)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)

func set_trail_enabled(enabled: bool) -> void:
	if trail_enabled == enabled:
		return
	trail_enabled = enabled
	trail_enabled_changed.emit(enabled)
	if not enabled:
		_points.clear()
		_rebuild_mesh()

func clear_trail() -> void:
	_points.clear()
	_last_pos = global_position
	_rebuild_mesh()
