extends Node3D

## Floor Markings Generator
## Builds flat quads for lane lines, firing line, arrows, spawn ring, and number labels.

@onready var QUAD_SIZE := Vector2(0.12, 1.5)
@onready var ARROW_WIDTH := 0.1
@onready var ARROW_HEIGHT := 0.5
@onready var FONT_SIZE := 96
@onready var PIXEL_SIZE := 0.01
@onready var Z_OFFSET := 0.012

func _ready() -> void:
	group = "floor_markings"
	_build_lane_lines()
	_build_firing_line()
	_build_arrows()
	_build_spawn_ring()
	_build_numbers()

func _build_lane_lines() -> void:
	var material := _create_material(Color.white)
	for x in [-4, 4]:
		for z in range(-55, -10):
			if (z - (-55)) % 3 == 0:
				continue
			var quad := _create_quad(material, Vector3(x, Z_OFFSET, z))
			quad.scale.x *= 1.5

func _build_firing_line() -> void:
	var material := _create_material(Color.yellow)
	var quad := _create_quad(material, Vector3(0, Z_OFFSET, 30))
	quad.scale.y *= 1.5

func _build_arrows() -> void:
	var material := _create_material(Color.white.with_alpha(0.4))
	for z in range(-50, 50, 10):
		var arrow := _create_arrow(material, Vector3(0, Z_OFFSET, z))

func _build_spawn_ring() -> void:
	var material := _create_material(Color.white)
	var ring := MeshInstance3D.new()
	ring.mesh = CylinderMesh.new()
	ring.mesh.radius_top = 3
	ring.mesh.radius_bottom = 3
	ring.mesh.height = 0.01
	ring.material_override = material
	ring.rotation_degrees.x = -90
	add_child(ring)

func _build_numbers() -> void:
	var font := load("res://fonts/arial.ttf")
	for i in range(1, 6):
		var label := Label3D.new()
		label.text = str(i)
		label.font_size = FONT_SIZE
		label.pixel_size = PIXEL_SIZE
		label.color = Color.white
		label.transform.origin = Vector3((i - 3) * 10, Z_OFFSET, 0)
		label.rotation_degrees.x = -90
		add_child(label)

func _create_quad(material: Material, position: Vector3) -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	quad.mesh = QuadMesh.new()
	quad.mesh.size = QUAD_SIZE
	quad.material_override = material
	quad.transform.origin = position
	add_child(quad)
	return quad

func _create_arrow(material: Material, position: Vector3) -> Node3D:
	var arrow := Node3D.new()
	arrow.transform.origin = position
	add_child(arrow)

	var left_quad := _create_quad(material, Vector3(-ARROW_WIDTH / 2, 0, ARROW_HEIGHT))
	left_quad.rotation_degrees.y = 45

	var right_quad := _create_quad(material, Vector3(ARROW_WIDTH / 2, 0, ARROW_HEIGHT))
	right_quad.rotation_degrees.y = -45

	return arrow

func _create_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	material.features |= StandardMaterial3D.FEATURE_TRANSPARENT_SCISSOR
	return material
