extends Node3D

## Mount the back center against a wall with the lettering facing +Z.
const PANEL_SIZE := Vector3(1.6, 0.8, 0.08)
const PANEL_COLOR := Color("#222c34")
const RED_INK := Color("#db6060")
const BLUE_INK := Color("#649be0")
const ROW_OFFSET := 0.17
const FACE_GAP := 0.002
const FONT_SIZE := 80
const PIXEL_SIZE := 0.003


func _ready() -> void:
	add_to_group("hub_signs")

	var finish := StandardMaterial3D.new()
	finish.albedo_color = PANEL_COLOR
	finish.roughness = 1.0
	var box := BoxMesh.new()
	box.size = PANEL_SIZE
	box.material = finish
	var panel := MeshInstance3D.new()
	panel.mesh = box
	panel.position.z = PANEL_SIZE.z * 0.5
	add_child(panel)

	_add_label("Team Red", RED_INK, ROW_OFFSET)
	_add_label("Team Blue", BLUE_INK, -ROW_OFFSET)


func _add_label(caption: String, ink: Color, height: float) -> void:
	var label := Label3D.new()
	label.text = caption
	label.modulate = ink
	label.font_size = FONT_SIZE
	label.pixel_size = PIXEL_SIZE
	label.outline_size = 0
	label.position = Vector3(0.0, height, PANEL_SIZE.z + FACE_GAP)
	add_child(label)
