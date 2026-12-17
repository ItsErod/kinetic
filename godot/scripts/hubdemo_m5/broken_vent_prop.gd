extends Node3D

@export var vent_size: float = 1.0
@export var damage_level: int = 0

var vent_mesh: MeshInstance3D
var grime_decals: Array[Decal]
var ambient_light: Node

func _ready() -> void:
	# Create vent mesh
	vent_mesh = MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = Vector3(vent_size, vent_size / 2, vent_size)
	vent_mesh.mesh = box_mesh
	add_child(vent_mesh)

	# Create grime decals
	grime_decals = []
	for i in range(3):
		var decal := Decal.new()
		decal.texture = load("res://assets/decals/grime.png")
		decal.size = Vector3(vent_size, vent_size / 2, vent_size)
		decal.transform.origin = Vector3(randf() * vent_size - vent_size / 2, randf() * (vent_size / 4), randf() * vent_size - vent_size / 2)
		add_child(decal)
		grime_decals.append(decal)

	# Create ambient light
	ambient_light = Node.new()
	add_child(ambient_light)

	# Register input actions
	if not InputMap.has_action("inspect"):
		InputMap.add_action("inspect")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	if not InputMap.action_has_event("inspect", ev):
		InputMap.action_add_event("inspect", ev)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.action == "inspect":
		print("Inspecting vent prop")
