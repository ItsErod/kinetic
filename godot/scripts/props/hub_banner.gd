extends StaticBody3D

## Mount at the center of the top rail. The banner hangs down facing +Z.
const BANNER_SIZE := Vector2(1.2, 2.0)
const RAIL_SIZE := Vector3(1.4, 0.08, 0.08)
const RAIL_COLOR := Color("#27343d")
const CLOTH_COLOR := Color("#e5ac51")

@export var banner_texture: Texture


func _ready() -> void:
	add_to_group("hub_props")

	var shape := BoxShape3D.new()
	shape.size = RAIL_SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	add_child(collision)

	var metal := StandardMaterial3D.new()
	metal.albedo_color = RAIL_COLOR
	var rail := BoxMesh.new()
	rail.size = RAIL_SIZE
	rail.material = metal
	var mount := MeshInstance3D.new()
	mount.mesh = rail
	add_child(mount)

	var cloth := StandardMaterial3D.new()
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	if banner_texture is Texture2D:
		cloth.albedo_texture = banner_texture as Texture2D
	else:
		cloth.albedo_color = CLOTH_COLOR

	var quad := QuadMesh.new()
	quad.size = BANNER_SIZE
	quad.material = cloth
	var banner := MeshInstance3D.new()
	banner.mesh = quad
	banner.position.y = -BANNER_SIZE.y * 0.5
	add_child(banner)
