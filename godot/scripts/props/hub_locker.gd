extends StaticBody3D

const BODY_SIZE := Vector3(0.6, 1.9, 0.55)
const DOOR_SIZE := Vector3(0.54, 1.78, 0.025)
const FRONT := BODY_SIZE.z * 0.5 + DOOR_SIZE.z
const VENT_SIZE := Vector3(0.32, 0.014, 0.006)
const VENT_COUNT := 4
const VENT_TOP := 1.68
const VENT_SPACING := 0.04
const HANDLE_SIZE := Vector3(0.035, 0.16, 0.04)
const HANDLE_X := 0.2
const FRAME_COLOR := Color("#27343d")
const DOOR_COLOR := Color("#52727b")
const HANDLE_COLOR := Color("#e5ac51")

@export var locker_texture: Texture2D


func _ready() -> void:
	add_to_group("hub_props")

	var center := Vector3.UP * (BODY_SIZE.y * 0.5)
	var shape := BoxShape3D.new()
	shape.size = BODY_SIZE + Vector3.BACK * DOOR_SIZE.z
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = center + Vector3.BACK * (DOOR_SIZE.z * 0.5)
	add_child(collision)

	var frame := StandardMaterial3D.new()
	frame.albedo_color = FRAME_COLOR
	var door := StandardMaterial3D.new()
	if locker_texture != null:
		door.albedo_texture = locker_texture
	else:
		door.albedo_color = DOOR_COLOR
	var handle := StandardMaterial3D.new()
	handle.albedo_color = HANDLE_COLOR

	_add_box(BODY_SIZE, center, frame)
	_add_box(DOOR_SIZE, center + Vector3.BACK * (FRONT - DOOR_SIZE.z * 0.5), door)
	_add_box(HANDLE_SIZE, Vector3(HANDLE_X, center.y, FRONT + HANDLE_SIZE.z * 0.5), handle)
	for index in range(VENT_COUNT):
		var height := VENT_TOP - index * VENT_SPACING
		_add_box(VENT_SIZE, Vector3(0, height, FRONT + VENT_SIZE.z * 0.5), frame)


func _add_box(size: Vector3, offset: Vector3, material: StandardMaterial3D) -> void:
	var box := BoxMesh.new()
	box.size = size
	var part := MeshInstance3D.new()
	part.mesh = box
	part.material_override = material
	part.position = offset
	add_child(part)
