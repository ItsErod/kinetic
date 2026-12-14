## Autoload or child of the player CharacterBody3D.
extends Node3D

signal trail_started
signal trail_ended

@export var trail_color: Color = Color(1.0, 0.25, 0.2)
@export var trail_duration: float = 1.0

var _points: Array[Vector3] = []
var _timers: Array[float] = []
var _mesh: MeshInstance3D
var _last_pos: Vector3
var _active: bool = false

func _ready() -> void:
	add_to_group("player_movement_trail")
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _build_mesh()
	add_child(_mesh)
	_last_pos = global_position

func _process(delta: float) -> void:
	if not _active:
		return
	var dist: float = global_position.distance_to(_last_pos)
	if dist > 0.05:
		_points.append(global_position)
		_timers.append(trail_duration)
		_last_pos = global_position
		if _points.size() > 64:
			_points.pop_front()
			_timers.pop_front()
	for i in range(_timers.size() - 1, -1, -1):
		_timers[i] -= delta
		if _timers[i] <= 0.0:
			_points.remove_at(i)
			_timers.remove_at(i)
	_mesh.mesh = _build_mesh()
	if _points.size() == 0:
		_active = false
		trail_ended.emit()

func start_trail() -> void:
	if not _active:
		_active = true
		_points.clear()
		_timers.clear()
		_last_pos = global_position
		trail_started.emit()

func stop_trail() -> void:
	_active = false
	_points.clear()
	_timers.clear()
	_mesh.mesh = _build_mesh()
	trail_ended.emit()

func _build_mesh() -> Mesh:
	var surf := SurfaceTool.new()
	surf.set_material(_make_material())
	if _points.size() < 2:
		surf.commit()
		return surf.mesh()
	for i in range(_points.size() - 1):
		var a: Vector3 = _points[i]
		var b: Vector3 = _points[i + 1]
		var dir: Vector3 = (b - a).normalized()
		var side: Vector3 = dir.cross(Vector3.UP).normalized()
		if side.length_squared() < 0.001:
			side = Vector3.RIGHT
		var r: float = 0.12
		var a1: Vector3 = a + side * r
		var a2: Vector3 = a - side * r
		var b1: Vector3 = b + side * r
		var b2: Vector3 = b - side * r
		surf.set_color(trail_color)
		surf.add_vertex(a1)
		surf.add_vertex(b1)
		surf.add_vertex(b2)
		surf.add_vertex(a2)
		surf.add_index(0)
		surf.add_index(1)
		surf.add_index(2)
		surf.add_index(0)
		surf.add_index(2)
		surf.add_index(3)
	surf.commit()
	return surf.mesh()

func _make_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = trail_color
	mat.vertex_color_use_as_albedo = true
	return mat
