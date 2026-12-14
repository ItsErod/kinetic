extends AnimatableBody3D

@export var segment_height: float = 0.3
@export var total_segments: int = 10
@export var slide_distance: float = 3.0
@export var animation_duration: float = 1.2

signal opened
signal closed

@onready var tween := create_tween()
@onready var segments: Array[Node3D] = []

func _ready() -> void:
	for i in range(total_segments):
		var box := MeshInstance3D.new()
		box.mesh = get_mesh("box")
		box.transform.origin.y = i * segment_height
		add_child(box)
		segments.append(box)

func open() -> void:
	toggle(true)

func close() -> void:
	toggle(false)

func toggle(opening: bool) -> void:
	if opening:
		tween.interpolate_property(self, "transform.origin.y", transform.origin.y, transform.origin.y + slide_distance, animation_duration, Tween.TRANS_QUAD, Tween.EASE_OUT).start()
	else:
		tween.interpolate_property(self, "transform.origin.y", transform.origin.y, transform.origin.y - slide_distance, animation_duration, Tween.TRANS_QUAD, Tween.EASE_IN).start()

func _on_tween_completed() -> void:
	if transform.origin.y >= (total_segments - 1) * segment_height:
		emit_signal("opened")
	elif transform.origin.y <= 0:
		emit_signal("closed")

func get_mesh(name: String) -> Mesh:
	var mesh_library := get_node_or_null("/root/MeshLibrary")
	if mesh_library != null and mesh_library.has_method("get_mesh") and mesh_library.get_mesh(name) != null:
		return mesh_library.get_mesh(name)
	return null
