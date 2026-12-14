## Autoload or child of a Node3D; group "fx".

extends Node3D

@export var color: Color = Color(0.25, 0.55, 1.0, 0.8)
@export var intensity: float = 1.0
@export var duration: float = 0.6

var _active: bool = false
var _timer: float = 0.0
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("fx")
	_mesh = MeshInstance3D.new()
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo = color
	sm.emission = color
	sm.emission_energy_multiplier = intensity
	_mat = sm
	_mesh.material_override = sm
	_mesh.mesh = _make_arc_mesh()
	add_child(_mesh)
	_mesh.visible = false
	_mesh.scale = Vector3.ONE * 0.001

func _process(delta: float) -> void:
	if not _active:
		return
	_timer -= delta
	if _timer <= 0.0:
		_deactivate()
		return
	var t: float = 1.0 - (_timer / duration)
	var s: float = 0.001 + (1.0 - t) * 1.0
	_mesh.scale = Vector3.ONE * s
	_mat.emission_energy_multiplier = intensity * (1.0 - t)
	_mat.albedo = color * (1.0 - t * 0.5)

func activate(pos: Vector3, dir: Vector3) -> void:
	_active = true
	_timer = duration
	_mesh.global_position = pos
	_mesh.rotation = Vector3.ZERO
	_mesh.scale = Vector3.ONE * 0.001
	_mesh.visible = true
	_mat.emission_energy_multiplier = intensity
	_mat.albedo = color
	_mat.emission = color

func _deactivate() -> void:
	_active = false
	_mesh.visible = false
	_mesh.scale = Vector3.ONE * 0.001

func _make_arc_mesh() -> Mesh:
	var arr: Array = []
	var segs: int = 16
	var radius: float = 0.8
	for i in range(segs + 1):
		var a: float = (float(i) / float(segs)) * PI
		var p := Vector3(cos(a) * radius, sin(a) * radius * 0.5, 0.0)
		arr.append(p)
	var mesh := Mesh.new()
	mesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP)
	for p in arr:
		mesh.surface_add_vertex(p)
	mesh.surface_end()
	return mesh

func _on_wall_slide(pos: Vector3, dir: Vector3) -> void:
	activate(pos, dir)

func _on_wall_slide_end() -> void:
	_deactivate()
