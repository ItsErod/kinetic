## Wallrun Arc Visual Effect - attach as a child of the player or a scene root; it draws a glowing arc along the wall during a wallrun.
extends Node3D

signal arc_started
signal arc_ended

@export var arc_color: Color = Color(1.0, 0.25, 0.2)
@export var thickness: float = 0.15
@export var duration: float = 1.2

var _active: bool = false
var _timer: float = 0.0
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _points: Array[Vector3] = []
var _last_pos: Vector3 = Vector3.ZERO
var _last_time: float = 0.0
var _player: Node3D


func _ready() -> void:
	add_to_group("Wallrun Arc")
	_mesh = MeshInstance3D.new()
	_mesh.name = "ArcMesh"
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = arc_color
	_mat.emission_enabled = true
	_mat.emission = arc_color
	_mat.emission_energy_multiplier = 2.0
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.alpha = 0.8
	_mesh.material_override = _mat
	add_child(_mesh)
	_player = get_tree().get_first_node_in_group("player")
	_last_pos = global_position
	_last_time = Time.get_ticks_msec() / 1000.0


func _process(delta: float) -> void:
	if not _active:
		return
	_timer -= delta
	if _timer <= 0.0:
		_end_arc()
		return
	_update_points()
	_rebuild_mesh()


func start_arc() -> void:
	if _active:
		return
	_active = true
	_timer = duration
	_points = []
	_last_pos = global_position
	_last_time = Time.get_ticks_msec() / 1000.0
	arc_started.emit()


func _end_arc() -> void:
	_active = false
	_points = []
	_mesh.mesh = null
	arc_ended.emit()


func _update_points() -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var pos: Vector3 = global_position
	if _player != null and is_instance_valid(_player):
		pos = _player.global_position
	var dt: float = now - _last_time
	if dt > 0.05:
		_points.append(pos)
		_last_pos = pos
		_last_time = now
		if _points.size() > 64:
			_points.pop_front()


func _rebuild_mesh() -> void:
	if _points.size() < 2:
		return
	var verts: PackedVector3Array = PackedVector3Array()
	var idx: PackedInt32Array = PackedInt32Array()
	var n: int = _points.size()
	for i in range(n):
		var p: Vector3 = _points[i]
		var dir: Vector3
		if i < n - 1:
			dir = (_points[i + 1] - p).normalized()
		else:
			dir = (p - _points[i - 1]).normalized()
		var up: Vector3 = Vector3.UP
		if absf(dir.dot(up)) > 0.99:
			up = Vector3.RIGHT
		var side: Vector3 = dir.cross(up).normalized() * thickness
		var upv: Vector3 = side.cross(dir).normalized() * thickness
		verts.append(p - side - upv)
		verts.append(p + side - upv)
		verts.append(p + side + upv)
		verts.append(p - side + upv)
	for i in range(n - 1):
		var a: int = i * 4
		var b: int = (i + 1) * 4
		idx.append_array([a, a + 1, b + 1, a, b + 1, b, b, b + 1, b + 2, b, b + 2, b + 3, b + 3, b + 2, a + 2, b + 3, a + 2, a + 3, a + 3, a + 2, a])
	var arr: ArrayMesh = ArrayMesh.new()
	arr.clear_surfaces()
	var arrays: Array = [verts, idx]
	arr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh.mesh = arr
