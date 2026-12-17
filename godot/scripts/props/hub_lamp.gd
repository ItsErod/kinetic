extends StaticBody3D

## Ceiling fixture with its origin at the center of the mounting plate.
const LAMP_COUNT := 4
const SPACING := 0.55
const PLATE_SIZE := Vector3(LAMP_COUNT * SPACING, 0.08, 0.4)
const RIM_SIZE := Vector3(0.46, 0.09, 0.34)
const LENS_SIZE := Vector3(0.4, 0.04, 0.28)
const FRAME_COLOR := Color("#27343d")
const RIM_COLOR := Color("#52727b")
const LIGHT_COLOR := Color("#ffe4ae")
const LIGHT_RANGE := 3.5
const LIGHT_ENERGY := 0.75
const LIGHT_OFFSET := 0.12

@export var lamp_texture: Texture2D


func _ready() -> void:
	add_to_group("hub_props")

	var frame := StandardMaterial3D.new()
	frame.albedo_color = FRAME_COLOR
	var rim := StandardMaterial3D.new()
	rim.albedo_color = RIM_COLOR
	var lens := StandardMaterial3D.new()
	lens.emission_enabled = true
	lens.emission = LIGHT_COLOR
	if lamp_texture != null:
		lens.albedo_texture = lamp_texture
		lens.emission_texture = lamp_texture
	else:
		lens.albedo_color = LIGHT_COLOR

	var depth := PLATE_SIZE.y + RIM_SIZE.y + LENS_SIZE.y
	var shape := BoxShape3D.new()
	shape.size = Vector3(PLATE_SIZE.x, depth, PLATE_SIZE.z)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3.DOWN * (depth * 0.5)
	add_child(collision)

	_add_box(PLATE_SIZE, Vector3.DOWN * (PLATE_SIZE.y * 0.5), frame)
	for index in range(LAMP_COUNT):
		var x := (index - (LAMP_COUNT - 1) * 0.5) * SPACING
		_add_box(RIM_SIZE, Vector3(x, -PLATE_SIZE.y - RIM_SIZE.y * 0.5, 0), rim)
		_add_box(LENS_SIZE, Vector3(x, -depth + LENS_SIZE.y * 0.5, 0), lens)

		var light := OmniLight3D.new()
		light.position = Vector3(x, -depth - LIGHT_OFFSET, 0)
		light.light_color = LIGHT_COLOR
		light.light_energy = LIGHT_ENERGY
		light.omni_range = LIGHT_RANGE
		add_child(light)


func _add_box(size: Vector3, offset: Vector3, material: StandardMaterial3D) -> void:
	var box := BoxMesh.new()
	box.size = size
	var part := MeshInstance3D.new()
	part.mesh = box
	part.material_override = material
	part.position = offset
	add_child(part)
