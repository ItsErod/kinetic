extends StaticBody3D

## Back center mounts flush against a wall, with the lettering facing +Z.
const LOCKER_MOUNT := Vector3(-40.2, 3.9, -40.5)
const BRIEFING_MOUNT := Vector3(-40.2, 3.9, -16.5)
const FACE_WEST := -PI * 0.5
const TEAM_BLUE := Color(0.18, 0.44, 0.82)
const PANEL_SIZE := Vector3(1.8, 0.55, 0.08)
const FACE_GAP := 0.002
const FONT_SIZE := 96
const PIXEL_SIZE := 0.0028


func _ready() -> void:
	# An unpositioned hub part covers both doorways. Keep manual placements intact.
	if position == Vector3.ZERO:
		var hub := get_tree().get_first_node_in_group("hub_rooms") as Node3D
		if hub != null:
			global_transform = hub.global_transform * Transform3D(Basis(Vector3.UP, FACE_WEST), LOCKER_MOUNT)
			var second := get_script().new() as StaticBody3D
			second.position = to_local(hub.to_global(BRIEFING_MOUNT))
			add_child(second)

	add_to_group("sign_blue")
	add_to_group("hub_props")

	var center := Vector3.BACK * (PANEL_SIZE.z * 0.5)
	var shape := BoxShape3D.new()
	shape.size = PANEL_SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = center
	add_child(collision)

	var paint := StandardMaterial3D.new()
	paint.albedo_color = TEAM_BLUE
	var box := BoxMesh.new()
	box.size = PANEL_SIZE
	box.material = paint
	var panel := MeshInstance3D.new()
	panel.mesh = box
	panel.position = center
	add_child(panel)

	var label := Label3D.new()
	label.text = "TEAM BLUE"
	label.font_size = FONT_SIZE
	label.pixel_size = PIXEL_SIZE
	label.outline_size = 0
	label.position.z = PANEL_SIZE.z + FACE_GAP
	add_child(label)
