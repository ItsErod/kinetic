extends Node3D
## Wall vent with its mounting surface at local Z = 0 and its face toward +Z.

const DEFAULT_RPM := 42.0
const SECONDS_PER_MINUTE := 60.0
const FRAME_SIZE := Vector3(1.2, 1.2, 0.08)
const OPENING_RADIUS := 0.51
const RECESS_DEPTH := 0.02
const ROTOR_Z := 0.16
const GUARD_Z := 0.23
const RIM_WIDTH := 0.04
const BOLT_RADIUS := 0.035
const BOLT_OFFSET := 0.51
const BLADE_COUNT := 6
const BLADE_SIZE := Vector3(0.37, 0.15, 0.02)
const BLADE_OFFSET := 0.29
const BLADE_PITCH := 22.0
const HUB_RADIUS := 0.14
const HUB_DEPTH := 0.1
const BAR_PAIRS := 4
const BAR_WIDTH := 0.018
const FRAME_COLOR := Color("#425461")
const RECESS_COLOR := Color("#10191f")
const STEEL_COLOR := Color("#899fa6")
const ACCENT_COLOR := Color("#edac42")

## Signed revolutions per minute. Set to zero to stop the rotor.
@export var speed: float = DEFAULT_RPM
## Optional rotor mesh centered on the local Z axis, inside the guard.
@export var model: Mesh

var _rotor: Node3D


func _ready() -> void:
	add_to_group("hub_props")
	var frame := _material(FRAME_COLOR)
	var steel := _material(STEEL_COLOR)
	var dark := _material(RECESS_COLOR)
	_build_housing(frame, dark)

	_rotor = Node3D.new()
	_rotor.name = "Rotor"
	_rotor.position.z = ROTOR_Z
	add_child(_rotor)
	if model != null:
		_mount(_rotor, model, Vector3.ZERO)
	else:
		_build_rotor(steel, dark)
	_build_guard(frame)


func _process(delta: float) -> void:
	if is_instance_valid(_rotor) and speed != 0.0:
		_rotor.rotate_z(TAU * speed * delta / SECONDS_PER_MINUTE)


func _build_housing(frame: Material, dark: Material) -> void:
	var plate := BoxMesh.new()
	plate.size = FRAME_SIZE
	plate.material = frame
	_mount(self, plate, Vector3.BACK * FRAME_SIZE.z * 0.5)

	var recess := _disc(OPENING_RADIUS, RECESS_DEPTH, dark)
	_mount(self, recess, Vector3.BACK * (FRAME_SIZE.z + RECESS_DEPTH * 0.5)).rotate_x(PI * 0.5)

	var bolt := _disc(BOLT_RADIUS, RECESS_DEPTH, dark)
	bolt.radial_segments = 6
	for x in [-BOLT_OFFSET, BOLT_OFFSET]:
		for y in [-BOLT_OFFSET, BOLT_OFFSET]:
			_mount(self, bolt, Vector3(x, y, FRAME_SIZE.z)).rotate_x(PI * 0.5)


func _build_rotor(steel: Material, dark: Material) -> void:
	var blade := BoxMesh.new()
	blade.size = BLADE_SIZE
	blade.material = steel
	for i in range(BLADE_COUNT):
		var angle := TAU * i / BLADE_COUNT
		var offset := Vector3.RIGHT.rotated(Vector3.BACK, angle) * BLADE_OFFSET
		var vane := _mount(_rotor, blade, offset)
		vane.rotate_x(deg_to_rad(BLADE_PITCH))
		vane.rotate_z(angle)

	_mount(_rotor, _disc(HUB_RADIUS, HUB_DEPTH, dark), Vector3.ZERO).rotate_x(PI * 0.5)
	# An off-center paint mark makes the direction of rotation visible.
	var mark := _disc(BOLT_RADIUS, RECESS_DEPTH, _material(ACCENT_COLOR))
	_mount(_rotor, mark, Vector3(HUB_RADIUS * 0.5, 0.0, HUB_DEPTH * 0.5)).rotate_x(PI * 0.5)


func _build_guard(frame: Material) -> void:
	var rim := TorusMesh.new()
	rim.inner_radius = OPENING_RADIUS - RIM_WIDTH
	rim.outer_radius = OPENING_RADIUS + RIM_WIDTH
	rim.material = frame
	var ring := _mount(self, rim, Vector3.BACK * GUARD_Z)
	ring.rotate_x(PI * 0.5)

	# Each horizontal bar ends on the centerline of the circular rim.
	var spacing := OPENING_RADIUS / (BAR_PAIRS + 1)
	for i in range(-BAR_PAIRS, BAR_PAIRS + 1):
		var y := spacing * i
		var half_span := sqrt(OPENING_RADIUS * OPENING_RADIUS - y * y)
		var bar := BoxMesh.new()
		bar.size = Vector3(half_span * 2.0, BAR_WIDTH, BAR_WIDTH)
		bar.material = frame
		_mount(self, bar, Vector3(0.0, y, GUARD_Z))


func _disc(radius: float, depth: float, finish: Material) -> CylinderMesh:
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = depth
	disc.material = finish
	return disc


func _mount(parent: Node3D, mesh: Mesh, offset: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = offset
	parent.add_child(part)
	return part


func _material(color: Color) -> StandardMaterial3D:
	var finish := StandardMaterial3D.new()
	finish.albedo_color = color
	return finish
