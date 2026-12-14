## Child of a Node3D; adds itself to group "trigger_volumes".
class_name TriggerVolume
extends Area3D

signal entered(body: Node3D)
signal exited(body: Node3D)
signal triggered

@export var size: Vector3 = Vector3(2.0, 2.0, 2.0)
@export var show_debug: bool = false
@export var filter_group: String = "player"
@export var once: bool = false
@export var enabled: bool = true

var _triggered: bool = false
var _debug_mesh: MeshInstance3D

func _ready() -> void:
	add_to_group("trigger_volumes")
	_build_shape()
	_build_debug()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_apply_enabled()

func _build_shape() -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	add_child(col)

func _build_debug() -> void:
	if not show_debug:
		return
	_debug_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	_debug_mesh.mesh = box
	_debug_mesh.visible = true
	add_child(_debug_mesh)

func _apply_enabled() -> void:
	monitoring = enabled
	monitorable = enabled
	if _debug_mesh != null:
		_debug_mesh.visible = enabled

func set_enabled(v: bool) -> void:
	enabled = v
	_apply_enabled()

func reset() -> void:
	_triggered = false
	enabled = true
	_apply_enabled()

func _on_body_entered(body: Node3D) -> void:
	if not enabled or _triggered:
		return
	if filter_group != "" and not body.is_in_group(filter_group):
		return
	entered.emit(body)
	_notify_listeners(body, true)
	_triggered = true
	triggered.emit()

func _on_body_exited(body: Node3D) -> void:
	if not enabled:
		return
	if filter_group != "" and not body.is_in_group(filter_group):
		return
	exited.emit(body)
	_notify_listeners(body, false)

func _notify_listeners(body: Node3D, is_enter: bool) -> void:
	var listeners := get_tree().get_nodes_in_group("listens_to_triggers")
	for node in listeners:
		if node == null:
			continue
		if is_enter:
			if node.has_method("on_trigger_enter"):
				node.on_trigger_enter(body)
		else:
			if node.has_method("on_trigger_exit"):
				node.on_trigger_exit(body)
