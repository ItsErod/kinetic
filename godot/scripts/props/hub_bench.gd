extends StaticBody3D

## Two benches with the origin on the floor midway between them.
const BENCH_SPACING := 2.6
const SEAT_SIZE := Vector3(2.0, 0.08, 0.5)
const SEAT_HEIGHT := 0.46
const SUPPORT_SIZE := Vector3(0.12, SEAT_HEIGHT - SEAT_SIZE.y, 0.42)
const SUPPORT_OFFSET := 0.76
const TRIM_SIZE := Vector3(0.12, 0.035, 0.01)
const FRAME_COLOR := Color("#27343d")
const SEAT_COLOR := Color("#52727b")
const TRIM_COLOR := Color("#e5ac51")

@export var bench_texture: Texture2D


func _ready() -> void:
	add_to_group("hub_props")

	var seat := StandardMaterial3D.new()
	if bench_texture != null:
		seat.albedo_texture = bench_texture
	else:
		seat.albedo_color = SEAT_COLOR
	var frame := StandardMaterial3D.new()
	frame.albedo_color = FRAME_COLOR
	var trim := StandardMaterial3D.new()
	trim.albedo_color = TRIM_COLOR

	var shape := BoxShape3D.new()
	shape.size = Vector3(SEAT_SIZE.x, SEAT_HEIGHT, SEAT_SIZE.z)
	for direction in [Vector3.LEFT, Vector3.RIGHT]:
		var base: Vector3 = direction * (BENCH_SPACING * 0.5)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = base + Vector3.UP * (SEAT_HEIGHT * 0.5)
		add_child(collision)

		var center := base + Vector3.UP * (SEAT_HEIGHT - SEAT_SIZE.y * 0.5)
		_add_box(SEAT_SIZE, center, seat)
		for x in [-SUPPORT_OFFSET, SUPPORT_OFFSET]:
			_add_box(SUPPORT_SIZE, base + Vector3(x, SUPPORT_SIZE.y * 0.5, 0), frame)
			_add_box(TRIM_SIZE, center + Vector3(x, 0, (SEAT_SIZE.z + TRIM_SIZE.z) * 0.5), trim)


func _add_box(size: Vector3, offset: Vector3, material: StandardMaterial3D) -> void:
	var box := BoxMesh.new()
	box.size = size
	var part := MeshInstance3D.new()
	part.mesh = box
	part.material_override = material
	part.position = offset
	add_child(part)
