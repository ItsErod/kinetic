extends Node3D

## Mount at the center of the top rail with the lettering facing +Z.
const CLOTH_SIZE := Vector2(1.2, 2.0)
const RAIL_SIZE := Vector3(1.4, 0.08, 0.08)
const CLOTH_COLOR := Color("#343339")
const RAIL_COLOR := Color("#201f21")
const INK_COLOR := Color("#c5bfb2")
const FONT_SIZE := 96
const PIXEL_SIZE := 0.0022
const INK_OFFSET := 0.005


func _ready() -> void:
	add_to_group("hub_banners")
	add_to_group("hub_props")

	var iron := StandardMaterial3D.new()
	iron.albedo_color = RAIL_COLOR
	var rail := BoxMesh.new()
	rail.size = RAIL_SIZE
	rail.material = iron
	var mount := MeshInstance3D.new()
	mount.mesh = rail
	add_child(mount)

	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = CLOTH_COLOR
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var quad := QuadMesh.new()
	quad.size = CLOTH_SIZE
	quad.material = cloth
	var banner := MeshInstance3D.new()
	banner.mesh = quad
	banner.position.y = -CLOTH_SIZE.y * 0.5
	add_child(banner)

	var label := Label3D.new()
	label.text = "Overcast"
	label.font_size = FONT_SIZE
	label.pixel_size = PIXEL_SIZE
	label.outline_size = 0
	label.modulate = INK_COLOR
	label.double_sided = false
	label.position.z = INK_OFFSET
	banner.add_child(label)
