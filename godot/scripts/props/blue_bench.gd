extends StaticBody3D

## Floor origin at the center of a single hub bench.
const SEAT_SIZE := Vector3(2.0, 0.08, 0.5)
const SEAT_HEIGHT := 0.46
const SUPPORT_SIZE := Vector3(0.12, SEAT_HEIGHT - SEAT_SIZE.y, 0.42)
const SUPPORT_OFFSET := 0.76
const STORM_BLUE := Color("#36547a")
const DARK_STEEL := Color("#222d38")
const MATTE_ROUGHNESS := 0.92


func _ready() -> void:
	add_to_group("hub_benches")
	add_to_group("hub_props")

	var shape := BoxShape3D.new()
	shape.size = Vector3(SEAT_SIZE.x, SEAT_HEIGHT, SEAT_SIZE.z)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = SEAT_HEIGHT * 0.5
	add_child(collision)

	var seat := _box(SEAT_SIZE, STORM_BLUE)
	var supports := _box(SUPPORT_SIZE, DARK_STEEL)
	_add_part(seat, Vector3.UP * (SEAT_HEIGHT - SEAT_SIZE.y * 0.5))
	for x in [-SUPPORT_OFFSET, SUPPORT_OFFSET]:
		_add_part(supports, Vector3(x, SUPPORT_SIZE.y * 0.5, 0.0))


func _box(size: Vector3, color: Color) -> BoxMesh:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = MATTE_ROUGHNESS
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	return box


func _add_part(mesh: BoxMesh, offset: Vector3) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = offset
	add_child(part)
