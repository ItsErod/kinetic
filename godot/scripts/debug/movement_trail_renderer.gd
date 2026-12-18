## Child of a Node3D; renders a fading movement trail for debugging.
extends Node3D

signal trail_started
signal trail_ended

@export var trail_color: Color = Color(1.0, 0.25, 0.2)
@export var trail_duration: float = 2.0

var _points: Array = []
var _times: Array = []
var _mesh: Mesh
var _surface: SurfaceTool
var _last_pos: Vector3
var _active: bool = false
var _elapsed: float = 0.0

func _ready() -> void:
	_mesh = Mesh.new()
	var sm := SurfaceTool.new()
	sm.begin(Mesh.PRIMITIVE_LINE_STRIP)
	_surface = sm
	_last_pos = global_position
	_active = false
	_points = []
	_times = []
	_elapsed = 0.0
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.mesh = _mesh
	add_child(mesh_instance)

func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta
	if _elapsed >= trail_duration:
		_active = false
		_points = []
		_times = []
		_surface = null
		trail_ended.emit()
		return
	var cur := global_position
	if cur.distance_to(_last_pos) > 0.05:
		_points.append(cur)
		_times.append(Time.get_ticks_msec() / 1000.0)
		_last_pos = cur
	_rebuild()

func start_trail() -> void:
	_active = true
	_elapsed = 0.0
	_points = [global_position]
	_times = [Time.get_ticks_msec() / 1000.0]
	_last_pos = global_position
	trail_started.emit()

func end_trail() -> void:
	_active = false
	_points = []
	_times = []
	_surface = null
	trail_ended.emit()

func _rebuild() -> void:
	if _points.size() < 2:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_LINE_STRIP)
	var now := Time.get_ticks_msec() / 1000.0
	for i in range(_points.size()):
		var age: float = now - _times[i]
		var t: float = clampf(1.0 - age / trail_duration, 0.0, 1.0)
		var c := trail_color
		c.a = t
		st.set_color(c)
		st.add_vertex(_points[i])
	st.generate_normals()
	_mesh.clear_surfaces()
	st.commit(_mesh)
