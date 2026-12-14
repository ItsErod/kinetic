extends Node3D

@export var team: String = "red"
@export var open_door: bool = false

func _ready():
	build(team, open_door)

func build(team: String, open_door: bool):
	var locker_body = MeshInstance3D.new()
	locker_body.mesh = BoxMesh.new()
	locker_body.scale = Vector3(1, 2, 0.5)
	add_child(locker_body)

	var locker_door = MeshInstance3D.new()
	locker_door.mesh = BoxMesh.new()
	locker_door.scale = Vector3(0.5, 2, 0.1)
	locker_door.position = Vector3(0.75, 0, 0)
	add_child(locker_door)

	var nameplate = MeshInstance3D.new()
	nameplate.mesh = BoxMesh.new()
	nameplate.scale = Vector3(0.5, 0.1, 0.1)
	nameplate.position = Vector3(0.75, 2.05, 0)
	nameplate.material_override = StandardMaterial3D.new()
	if team == "red":
		nameplate.material_override.albedo_color = Color(0.89, 0.1, 0.1)
	elif team == "blue":
		nameplate.material_override.albedo_color = Color(0.1, 0.3, 0.89)
	add_child(nameplate)

	if open_door:
		open()
	else:
		close()

func open():
	var door = get_child(1) as MeshInstance3D
	if door:
		door.rotation.y = deg_to_rad(70)

func close():
	var door = get_child(1) as MeshInstance3D
	if door:
		door.rotation.y = 0

func _enter_tree():
	add_to_group("locker")
