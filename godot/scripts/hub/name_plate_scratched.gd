## Child of a hub cradle node; draws a scratched "RECRUIT" plate with a deterministic seed.
extends Node3D

@export var seed_value: int = 1337
@export var plate_size: Vector2 = Vector2(1.4, 0.5)
@export var plate_height: float = 0.02
@export var scratch_count: int = 6
@export var scratch_color: Color = Color(0.05, 0.05, 0.06, 1.0)
@export var plate_color: Color = Color(0.18, 0.19, 0.21, 1.0)
@export var text_color: Color = Color(0.85, 0.86, 0.88, 1.0)

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func name_plate() -> String:
	return "RECRUIT"


func _ready() -> void:
	_rng.seed = seed_value
	_build_plate()
	_build_label()
	_build_scratches()


func _build_plate() -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(plate_size.x, plate_height, plate_size.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = plate_color
	mat.roughness = 0.9
	mesh.material = mat
	var plate := MeshInstance3D.new()
	plate.mesh = mesh
	plate.position = Vector3(0.0, 0.0, 0.0)
	add_child(plate)


func _build_label() -> void:
	var label := Label3D.new()
	label.text = name_plate()
	label.font_size = 48
	label.modulate = text_color
	label.position = Vector3(0.0, plate_height * 0.5 + 0.01, 0.0)
	label.scale = Vector3(0.01, 0.01, 0.01)
	add_child(label)


func _build_scratches() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = scratch_color
	mat.roughness = 1.0
	mat.metallic = 0.0

	for i in scratch_count:
		var thickness := 0.005 + _rng.randf() * 0.01
		var length := plate_size.x * (0.3 + _rng.randf() * 0.6)
		var x_off := (_rng.randf() * 2.0 - 1.0) * (plate_size.x * 0.4)
		var y_off := plate_height * 0.5 + 0.012 + _rng.randf() * 0.005
		var z_off := (_rng.randf() * 2.0 - 1.0) * (plate_size.y * 0.3)
		var rot_y := _rng.randf() * 0.4 - 0.2

		var mesh := BoxMesh.new()
		mesh.size = Vector3(length, thickness, thickness)
		mesh.material = mat

		var scratch := MeshInstance3D.new()
		scratch.mesh = mesh
		scratch.position = Vector3(x_off, y_off, z_off)
		scratch.rotation.y = rot_y
		add_child(scratch)
