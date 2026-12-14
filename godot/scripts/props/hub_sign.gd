extends StaticBody3D

## Wall sign with its origin at the center of the back and its face toward +Z.
const PANEL_SIZE := Vector3(1.6, 0.6, 0.08)
const FACE_SIZE := Vector2(1.52, 0.52)
const FACE_OFFSET := 0.002
const FRAME_COLOR := Color("#27343d")
const TEXT_COLOR := Color("#e5ac51")
const FONT_SIZE := 96
const PIXEL_SIZE := 0.004

@export var sign_texture: Texture2D


func _ready() -> void:
	add_to_group("hub_props")

	var center := Vector3.BACK * (PANEL_SIZE.z * 0.5)
	var shape := BoxShape3D.new()
	shape.size = PANEL_SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = center
	add_child(collision)

	var frame := StandardMaterial3D.new()
	frame.albedo_color = FRAME_COLOR
	var box := BoxMesh.new()
	box.size = PANEL_SIZE
	var panel := MeshInstance3D.new()
	panel.mesh = box
	panel.material_override = frame
	panel.position = center
	add_child(panel)

	var front := Vector3.BACK * (PANEL_SIZE.z + FACE_OFFSET)
	if sign_texture == null:
		var label := Label3D.new()
		label.text = "HUB"
		label.font_size = FONT_SIZE
		label.pixel_size = PIXEL_SIZE
		label.modulate = TEXT_COLOR
		label.position = front
		add_child(label)
		return

	var material := StandardMaterial3D.new()
	material.albedo_texture = sign_texture
	var quad := QuadMesh.new()
	quad.size = FACE_SIZE
	var face := MeshInstance3D.new()
	face.mesh = quad
	face.material_override = material
	face.position = front
	add_child(face)
