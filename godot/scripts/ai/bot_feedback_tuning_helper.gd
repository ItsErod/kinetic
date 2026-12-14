## Child node of a bot (CharacterBody3D) or any Node3D; add to group "bot_feedback" for scene-tree access.
extends Node3D

signal feedback_started(bot: Node3D, kind: String)
signal feedback_ended(bot: Node3D, kind: String)

@export var enabled: bool = true
@export var feedback_duration: float = 0.6
@export var feedback_scale: float = 1.0
@export var feedback_color: Color = Color(1.0, 0.25, 0.2)
@export var feedback_offset: Vector3 = Vector3(0.0, 1.6, 0.0)
@export var feedback_kind: String = "hit"

var _active: bool = false
var _timer: float = 0.0
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D

func _ready() -> void:
	add_to_group("bot_feedback")
	_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.25, 0.25, 0.25)
	_mesh.mesh = box
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = feedback_color
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_texture = null
	_mesh.material_override = _mat
	_mesh.visible = false
	_mesh.position = feedback_offset
	add_child(_mesh)
	if _mesh.has_signal("visibility_changed"):
		pass
	feedback_started.connect(_on_feedback_started)
	feedback_ended.connect(_on_feedback_ended)

func _process(delta: float) -> void:
	if not enabled:
		return
	if _active:
		_timer -= delta
		if _timer <= 0.0:
			_end_feedback()
		else:
			var t: float = clampf(_timer / feedback_duration, 0.0, 1.0)
			_mesh.scale = Vector3.ONE * (feedback_scale * t)
			_mat.albedo_color = feedback_color * t

func start_feedback(kind: String = "") -> void:
	if not enabled:
		return
	if kind != "":
		feedback_kind = kind
	_active = true
	_timer = feedback_duration
	_mesh.visible = true
	_mesh.scale = Vector3.ONE * feedback_scale
	feedback_started.emit(get_parent(), feedback_kind)

func end_feedback() -> void:
	_end_feedback()

func _end_feedback() -> void:
	if not _active:
		return
	_active = false
	_timer = 0.0
	_mesh.visible = false
	feedback_ended.emit(get_parent(), feedback_kind)

func adjust_duration(value: float) -> void:
	feedback_duration = maxf(0.05, value)

func adjust_scale(value: float) -> void:
	feedback_scale = maxf(0.1, value)

func adjust_color(color: Color) -> void:
	feedback_color = color
	if _mat != null:
		_mat.albedo_color = feedback_color

func adjust_offset(offset: Vector3) -> void:
	feedback_offset = offset
	if _mesh != null:
		_mesh.position = feedback_offset

func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		_end_feedback()

func _on_feedback_started(_bot: Node3D, _kind: String) -> void:
	pass

func _on_feedback_ended(_bot: Node3D, _kind: String) -> void:
	pass
