extends Node3D

@onready var material_lib = preload("res://materials/material_library.tres")
@onready var font_resource = preload("res://fonts/terminal_font.ttf")

func _ready() -> void:
	_create_doorways()

func _create_doorways() -> void:
	var doorway_positions = [
		Vector3(-12, 0, -6),
		Vector3(12, 0, -6),
		Vector3(-12, 0, 6),
		Vector3(12, 0, 6),
		Vector3(-6, 0, -12),
		Vector3(6, 0, -12)
	]

	for i in range(doorway_positions.size()):
		var pos = doorway_positions[i]
		var frame = _create_frame(pos, i + 1)
		add_child(frame)

func _create_frame(position: Vector3, bay_number: int) -> Node3D:
	var frame = Node3D.new()
	frame.position = position

	var steel_frame = _create_steel_frame()
	frame.add_child(steel_frame)

	var shutter = _create_shutter()
	frame.add_child(shutter)

	var header = _create_header()
	frame.add_child(header)

	var status_lamp = _create_status_lamp(position.x < 0)
	frame.add_child(status_lamp)

	var number_plate = _create_number_plate(bay_number)
	frame.add_child(number_plate)

	var light = _create_decorative_light()
	frame.add_child(light)

	return frame

func _create_steel_frame() -> Node3D:
	var frame = Node3D.new()

	var box_size = Vector3(3.0, 3.4, 0.15)
	var box_mesh = BoxMesh.new()
	box_mesh.size = box_size

	var box_material = material_lib.get_material("SteelFrame")
	var box_mesh_instance = MeshInstance3D.new()
	box_mesh_instance.mesh = box_mesh
	box_mesh_instance.material_override = box_material

	frame.add_child(box_mesh_instance)

	return frame

func _create_shutter() -> Node3D:
	var shutter = Node3D.new()

	var box_size = Vector3(3.0, 3.4, 0.15)
	var box_mesh = BoxMesh.new()
	box_mesh.size = box_size

	var shutter_material = material_lib.get_material("Shutter")
	var shutter_mesh_instance = MeshInstance3D.new()
	shutter_mesh_instance.mesh = box_mesh
	shutter_mesh_instance.material_override = shutter_material

	shutter.add_child(shutter_mesh_instance)

	return shutter

func _create_header() -> Node3D:
	var header = Node3D.new()

	var box_size = Vector3(3.0, 0.2, 0.15)
	var box_mesh = BoxMesh.new()
	box_mesh.size = box_size

	var header_material = material_lib.get_material("HeaderStripes")
	var header_mesh_instance = MeshInstance3D.new()
	header_mesh_instance.mesh = box_mesh
	header_mesh_instance.material_override = header_material

	header.position.y += 3.4 / 2 + 0.2 / 2
	header.add_child(header_mesh_instance)

	return header

func _create_status_lamp(is_red: bool) -> Node3D:
	var lamp = Node3D.new()

	var sphere_mesh = SphereMesh.new()
	sphere_mesh.radius = 0.1

	var lamp_color = is_red ? Color(1.0, 0.25, 0.2) : Color(0.25, 0.55, 1.0)
	var lamp_material = StandardMaterial3D.new()
	lamp_material.albedo_color = lamp_color
	lamp_material.emission_enabled = true
	lamp_material.emission_color = lamp_color * 10

	var lamp_mesh_instance = MeshInstance3D.new()
	lamp_mesh_instance.mesh = sphere_mesh
	lamp_mesh_instance.material_override = lamp_material

	lamp.position.y += 3.6
	lamp.add_child(lamp_mesh_instance)

	return lamp

func _create_number_plate(bay_number: int) -> Node3D:
	var number_plate = Node3D.new()

	var label = Label3D.new()
	label.text = "BAY " + str(bay_number)
	label.font = font_resource
	label.font_size = 64
	label.pixel_size = 0.01
	label.billboard = false
	label.rect_min_size = Vector2(2, 1)
	label.color = Color(1, 1, 1)

	number_plate.position.y += 3.8
	number_plate.add_child(label)

	return number_plate

func _create_decorative_light() -> Node3D:
	var light = Node3D.new()

	var point_light = PointLight3D.new()
	point_light.light_energy = 50
	point_light.range = 2
	point_light.specular = 0.5

	light.position.y += 4.0
	light.add_child(point_light)

	return light
