## Autoload this script as "WallMountLamp"

extends Node3D

@export var brightness: float = 1.0
@export var color: Color = Color(0.5, 0.5, 0.5)

@onready var hub_room = get_tree().get_first_node_in_group("hub_room")

func _ready() -> void:
	if hub_room == null:
		print("Hub room not found. Cannot create wall mount lamp.")
		return

	var lamp = create_lamp()
	hub_room.add_child(lamp)
	lamp.global_transform.origin = Vector3(0, 128, 0)  # Adjust position as needed
	lamp.global_transform.basis = Basis.IDENTITY.rotated(Vector3(0, 1, 0), deg_to_rad(-90))  # Adjust rotation as needed
	lamp.light.brightness = brightness
	lamp.light.color = color

func create_lamp() -> Node3D:
	var lamp = Node3D.new()
	lamp.name = "WallMountLamp"

	var light = SpotLight3D.new()
	light.range = 10.0
	lamp.add_child(light)

	var mesh_instance = MeshInstance3D.new()
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(2, 10, 2)
	mesh_instance.mesh = box_mesh
	lamp.add_child(mesh_instance)

	return lamp
