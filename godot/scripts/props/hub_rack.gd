extends StaticBody3D

## Two storage racks with the origin on the floor midway between them.
const RACK_SIZE := Vector3(1.2, 1.9, 0.55)
const RACK_SPACING := 1.4
const POST_WIDTH := 0.06
const POST_SIZE := Vector3(POST_WIDTH, RACK_SIZE.y, POST_WIDTH)
const POST_X := (RACK_SIZE.x - POST_WIDTH) * 0.5
const POST_Z := (RACK_SIZE.z - POST_WIDTH) * 0.5
const SHELF_SIZE := Vector3(RACK_SIZE.x - POST_WIDTH * 2, 0.06, RACK_SIZE.z)
const SHELF_COUNT := 5
const BOTTOM_HEIGHT := 0.13
const SHELF_STEP := (RACK_SIZE.y - SHELF_SIZE.y * 0.5 - BOTTOM_HEIGHT) / (SHELF_COUNT - 1)
const LABEL_SIZE := Vector3(0.16, 0.035, 0.006)
const FRAME_COLOR := Color("#27343d")
const SHELF_COLOR := Color("#52727b")
const LABEL_COLOR := Color("#e5ac51")

@export var rack_texture: Texture2D


func _ready() -> void:
	add_to_group("hub_props")

	var frame := StandardMaterial3D.new()
	frame.albedo_color = FRAME_COLOR
	var shelf := StandardMaterial3D.new()
	if rack_texture != null:
		shelf.albedo_texture = rack_texture
	else:
		shelf.albedo_color = SHELF_COLOR
	var label := StandardMaterial3D.new()
	label.albedo_color = LABEL_COLOR

	var shape := BoxShape3D.new()
	shape.size = RACK_SIZE
	for direction in [Vector3.LEFT, Vector3.RIGHT]:
		var base: Vector3 = direction * (RACK_SPACING * 0.5)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = base + Vector3.UP * (RACK_SIZE.y * 0.5)
		add_child(collision)

		for x in [-POST_X, POST_X]:
			for z in [-POST_Z, POST_Z]:
				_add_box(POST_SIZE, collision.position + Vector3(x, 0, z), frame)
		for index in range(SHELF_COUNT):
			var center := base + Vector3.UP * (BOTTOM_HEIGHT + index * SHELF_STEP)
			_add_box(SHELF_SIZE, center, shelf)
			_add_box(LABEL_SIZE, center + Vector3.BACK * ((SHELF_SIZE.z + LABEL_SIZE.z) * 0.5), label)


func _add_box(size: Vector3, offset: Vector3, material: StandardMaterial3D) -> void:
	var box := BoxMesh.new()
	box.size = size
	var part := MeshInstance3D.new()
	part.mesh = box
	part.material_override = material
	part.position = offset
	add_child(part)
