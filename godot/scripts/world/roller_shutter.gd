## A class for animating a sliding mechanism using segments.
extends AnimatableBody3D

## Height of each segment in the sliding mechanism.
@export var segment_height: float = 0.3
## Total number of segments in the sliding mechanism.
@export var total_segments: int = 10
## Distance the mechanism slides when opened or closed.
@export var slide_distance: float = 3.0
## Duration of the opening/closing animation.
@export var animation_duration: float = 1.2

## Signal emitted when the mechanism is fully opened.
signal opened
## Signal emitted when the mechanism is fully closed.
signal closed

@onready var tween := create_tween()
## Array to hold references to all segment nodes.
@onready var segments: Array[Node3D] = []

## Initializes the node by creating and positioning segment nodes.
func _ready() -> void:
	for i in range(total_segments):
		var box := MeshInstance3D.new()
		box.mesh = get_mesh("box")
		box.transform.origin.y = i * segment_height
		add_child(box)
		segments.append(box)

## Opens the sliding mechanism.
func open() -> void:
	toggle(true)

## Closes the sliding mechanism.
func close() -> void:
	toggle(false)

## Toggles the sliding mechanism between open and close states.
func toggle(opening: bool) -> void:
	if opening:
		tween.interpolate_property(self, "transform.origin.y", transform.origin.y, transform.origin.y + slide_distance, animation_duration, Tween.TRANS_QUAD, Tween.EASE_OUT).start()
	else:
		tween.interpolate_property(self, "transform.origin.y", transform.origin.y, transform.origin.y - slide_distance, animation_duration, Tween.TRANS_QUAD, Tween.EASE_IN).start()

## Handles completion of the tween animation.
func _on_tween_completed() -> void:
	if transform.origin.y >= (total_segments - 1) * segment_height:
		emit_signal("opened")
	elif transform.origin.y <= 0:
		emit_signal("closed")

## Retrieves a mesh from the mesh library by name.
func get_mesh(name: String) -> Mesh:
	var mesh_library := get_node_or_null("/root/MeshLibrary")
	if mesh_library != null and mesh_library.has_method("get_mesh") and mesh_library.get_mesh(name) != null:
		return mesh_library.get_mesh(name)
	return null
