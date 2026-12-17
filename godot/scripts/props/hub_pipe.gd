extends StaticBody3D

## Centered on local Y. Both flange faces sit flush with the ends so sections join.
const MaterialLib = preload("res://scripts/visual/material_lib.gd")
const DEFAULT_LENGTH := 4.0
const MIN_LENGTH := 0.3
const PIPE_RADIUS := 0.14
const FLANGE_RADIUS := 0.21
const FLANGE_DEPTH := 0.045
const NECK_DEPTH := 0.055
const NECK_RADIUS := 0.16
const ROUND_SEGMENTS := 32
const BOLTS_PER_END := 8
const BOLT_CIRCLE := 0.185
const BOLT_RADIUS := 0.014
const BOLT_DEPTH := 0.016
const HEX_SIDES := 6

@export var length: float = DEFAULT_LENGTH
## Optional finish for the barrel and tapered necks.
@export var material: Material


func _ready() -> void:
	add_to_group("hub_props")
	length = maxf(length, MIN_LENGTH)
	var steel := material
	if steel == null:
		steel = MaterialLib.get_material("metal_stained")
	var flange_finish := MaterialLib.get_material("metal_rusty")
	var bolt_finish := MaterialLib.get_material("gunmetal")

	var inner_face := length * 0.5 - FLANGE_DEPTH
	var barrel_length := length - 2.0 * (FLANGE_DEPTH + NECK_DEPTH)
	var barrel := _cylinder(PIPE_RADIUS, barrel_length, ROUND_SEGMENTS, steel)
	barrel.cap_top = false
	barrel.cap_bottom = false
	_place(barrel, 0.0)

	var flange := _cylinder(FLANGE_RADIUS, FLANGE_DEPTH, ROUND_SEGMENTS, flange_finish)
	var neck := _cylinder(PIPE_RADIUS, NECK_DEPTH, ROUND_SEGMENTS, steel)
	neck.top_radius = NECK_RADIUS
	neck.cap_top = false
	neck.cap_bottom = false
	for side in [-1.0, 1.0]:
		var flange_y: float = side * (inner_face + FLANGE_DEPTH * 0.5)
		_place(flange, flange_y)
		_add_collision(FLANGE_RADIUS, FLANGE_DEPTH, flange_y)
		_place(neck, side * (inner_face - NECK_DEPTH * 0.5), side < 0.0)
	_add_bolts(inner_face, bolt_finish)
	_add_collision(PIPE_RADIUS, inner_face * 2.0, 0.0)


func _add_collision(radius: float, height: float, y: float) -> void:
	var shape := CylinderShape3D.new()
	shape.height = height
	shape.radius = radius
	var collision := CollisionShape3D.new()
	collision.position.y = y
	collision.shape = shape
	add_child(collision)


func _cylinder(radius: float, height: float, sides: int, finish: Material) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 0
	mesh.material = finish
	return mesh


func _place(mesh: Mesh, y: float, inverted: bool = false) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position.y = y
	if inverted:
		part.rotation.x = PI
	add_child(part)


func _add_bolts(inner_face: float, finish: Material) -> void:
	# Batch both bolt circles into one draw call.
	var bolts := MultiMesh.new()
	bolts.transform_format = MultiMesh.TRANSFORM_3D
	bolts.mesh = _cylinder(BOLT_RADIUS, BOLT_DEPTH, HEX_SIDES, finish)
	bolts.instance_count = BOLTS_PER_END * 2
	var offset := Vector3.UP * (inner_face - BOLT_DEPTH * 0.5)
	for i in range(BOLTS_PER_END):
		var angle := TAU * i / BOLTS_PER_END
		var orientation := Basis(Vector3.UP, angle)
		var radial := orientation.x * BOLT_CIRCLE
		bolts.set_instance_transform(i, Transform3D(orientation, radial + offset))
		bolts.set_instance_transform(i + BOLTS_PER_END, Transform3D(orientation, radial - offset))

	var heads := MultiMeshInstance3D.new()
	heads.multimesh = bolts
	add_child(heads)
