extends Node3D
## CeilingFanSpin hangs below its local origin. Explicit builds keep caller placement.

const HANGAR_MOUNT := Vector3(0.0, 9.0, 20.0)
const HANGAR_RADIUS := 2.6
const SPEED_DEGREES := 40.0
const WOBBLE_DEGREES := 0.65
const BLADE_COUNT := 4
const ROTOR_DROP := 0.55
const CAST_IRON := Color(0.18, 0.17, 0.15)
const BLADE_GREY := Color(0.39, 0.39, 0.36)
const AMBER_PAINT := Color(0.62, 0.43, 0.19)
const METALLIC := 0.48
const ROUGHNESS := 0.69

var _assembly: Node3D
var _rotor: Node3D
var _angle := 0.0


func _ready() -> void:
	add_to_group("ceiling_fan")
	if _assembly == null:
		_mount_in_hangar.call_deferred()


func _mount_in_hangar() -> void:
	if not is_inside_tree() or _assembly != null:
		return
	var rooms := get_tree().get_first_node_in_group("hub_rooms") as Node3D
	if rooms == null or not rooms.has_method("loaded"):
		return
	global_transform = rooms.global_transform.translated_local(HANGAR_MOUNT)
	build(HANGAR_RADIUS)


func build(radius: float) -> void:
	if not is_finite(radius) or radius <= 0.0:
		return
	if _assembly != null:
		_assembly.scale = Vector3.ONE * radius
		return

	_assembly = Node3D.new()
	_assembly.name = "Suspension"
	_assembly.scale = Vector3.ONE * radius
	add_child(_assembly)
	var iron := _metal(CAST_IRON)
	var grey := _metal(BLADE_GREY)
	var amber := _metal(AMBER_PAINT)
	_cylinder(_assembly, "Mount", 0.105, 0.04, 0.02, iron)
	_cylinder(_assembly, "Rod", 0.022, 0.38, 0.23, grey)
	_cylinder(_assembly, "Motor", 0.125, 0.13, 0.455, iron)
	_cylinder(_assembly, "UpperRim", 0.135, 0.014, 0.408, grey)
	_cylinder(_assembly, "LowerRim", 0.135, 0.014, 0.505, grey)
	_cylinder(_assembly, "Spindle", 0.045, 0.05, 0.535, iron)

	_rotor = Node3D.new()
	_rotor.name = "Rotor"
	_rotor.position.y = -ROTOR_DROP
	_assembly.add_child(_rotor)
	_cylinder(_rotor, "Hub", 0.105, 0.052, 0.0, iron)
	_cylinder(_rotor, "Cap", 0.068, 0.018, 0.035, grey)
	for i in BLADE_COUNT:
		var arm := Node3D.new()
		arm.name = "Arm%d" % i
		arm.rotation.y = TAU * i / BLADE_COUNT
		_rotor.add_child(arm)
		_plate(arm, "Blade", Vector3(0.92, 0.012, 0.14), Vector3(0.54, 0, 0), grey)
		_plate(arm, "Bracket", Vector3(0.2, 0.014, 0.07), Vector3(0.18, -0.013, 0), iron)
		_plate(arm, "TipBand", Vector3(0.045, 0.013, 0.141), Vector3(0.93, 0, 0), amber)


func _process(delta: float) -> void:
	if not is_instance_valid(_rotor):
		return
	_angle = fmod(_angle + deg_to_rad(SPEED_DEGREES) * delta, TAU)
	_rotor.rotation = Vector3(deg_to_rad(WOBBLE_DEGREES) * sin(_angle), _angle, 0.0)


func _metal(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = METALLIC
	material.roughness = ROUGHNESS
	return material


func _cylinder(parent: Node3D, label: String, radius: float, height: float,
		drop: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	_attach(parent, label, mesh, Vector3.DOWN * drop, material)


func _plate(parent: Node3D, label: String, size: Vector3, offset: Vector3,
		material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_attach(parent, label, mesh, offset, material)


func _attach(parent: Node3D, label: String, mesh: Mesh, offset: Vector3,
		material: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.material_override = material
	part.position = offset
	parent.add_child(part)
