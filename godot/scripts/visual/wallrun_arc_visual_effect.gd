## Child of a Node3D; renders a wallrun arc trail.
extends Node3D

signal arc_started(arch_type: String)
signal arc_ended(arch_type: String)

@export var arc_color: Color = Color(1.0, 0.25, 0.2)
@export var arc_thickness: float = 0.15
@export var arc_duration: float = 0.6

@export var vertical_color: Color = Color(0.25, 0.55, 1.0)
@export var vertical_thickness: float = 0.12
@export var vertical_duration: float = 0.5

@export var horizontal_color: Color = Color(0.9, 0.8, 0.2)
@export var horizontal_thickness: float = 0.18
@export var horizontal_duration: float = 0.7

var _mesh: MeshInstance3D
var _material: StandardMaterial3D
var _active: bool = false
var _timer: float = 0.0
var _current_type: String = "vertical"


func _ready() -> void:
	add_to_group("wallrun_arc")
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _build_mesh()
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = arc_color
	_mesh.material_override = _material
	add_child(_mesh)
	_mesh.visible = false
	_apply_settings(_current_type)


func _build_mesh() -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.0, 1.0, 1.0)
	return mesh


func _apply_settings(arch_type: String) -> void:
	_current_type = arch_type
	if arch_type == "horizontal":
		_material.albedo_color = horizontal_color
		_mesh.scale = Vector3(horizontal_thickness, horizontal_thickness, 1.0)
	else:
		_material.albedo_color = vertical_color
		_mesh.scale = Vector3(vertical_thickness, vertical_thickness, 1.0)


func start_arc(arch_type: String = "vertical") -> void:
	_apply_settings(arch_type)
	_active = true
	_timer = _duration_for(arch_type)
	_mesh.visible = true
	_mesh.position = Vector3.ZERO
	_mesh.rotation = Vector3.ZERO
	arc_started.emit(arch_type)


func end_arc() -> void:
	if not _active:
		return
	_active = false
	_mesh.visible = false
	arc_ended.emit(_current_type)


func _duration_for(arch_type: String) -> float:
	if arch_type == "horizontal":
		return horizontal_duration
	return vertical_duration


func _process(delta: float) -> void:
	if not _active:
		return
	_timer -= delta
	if _timer <= 0.0:
		end_arc()
		return
	var t: float = clampf(_timer / _duration_for(_current_type), 0.0, 1.0)
	_material.albedo_color = _material.albedo_color * t
	_mesh.scale = _mesh.scale * (0.5 + 0.5 * t)
