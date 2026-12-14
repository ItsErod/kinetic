extends Node3D
## HangingLampSway pivots at its local origin. Explicit builds keep caller placement.

const BENCH_MOUNT := Vector3(52.25, 4.74, 6.55)
const BENCH_CORD := 1.92
const AMBER := Color("#D9C8A0")
const LIGHT_ENERGY := 1.6
const LIGHT_RANGE := 7.0
const SWING_DEGREES := 1.5
const PERIOD_SECONDS := 5.0
const PHASE_JITTER := 0.15
const CAGE_RADIUS := 0.185
const CAGE_BARS := 8
const BULB_DROP := 0.32
const GLASS_EMISSION := 1.15

var _pivot: Node3D
var _cord: MeshInstance3D
var _shade: Node3D
var _phase := randf_range(-PHASE_JITTER, PHASE_JITTER)


func _ready() -> void:
	add_to_group("practical_lamp")
	if _pivot == null:
		set_process(false)
		_mount_over_bench.call_deferred()


func _mount_over_bench() -> void:
	if _pivot != null or not is_inside_tree():
		return
	var rooms := get_tree().get_first_node_in_group("hub_rooms") as Node3D
	if rooms == null or not rooms.has_method("loaded"):
		return
	if "RoomArmory" not in rooms.call("loaded"):
		return
	# Use the room's live transform, offset from the fixed center lamp.
	for room in rooms.get_children():
		if room is Node3D and room.name == &"RoomArmory":
			global_transform = room.global_transform.translated_local(BENCH_MOUNT)
			build(BENCH_CORD)
			return


func build(cord_len: float) -> void:
	if not is_finite(cord_len) or cord_len <= 0.0:
		return
	if _pivot == null:
		var rubber := _finish(Color("#282724"), 0.0, 0.88)
		var iron := _finish(Color("#494640"), 0.65, 0.58)
		_cylinder(self, "CeilingPlate", 0.09, 0.07, 0.04, 0.02, iron)
		_pivot = Node3D.new()
		_pivot.name = "Pendulum"
		add_child(_pivot)
		_cord = _cylinder(_pivot, "Cord", 0.014, 0.014, cord_len, cord_len * 0.5, rubber)
		_shade = Node3D.new()
		_shade.name = "Shade"
		_pivot.add_child(_shade)
		_build_shade(iron)
		_pivot.rotation.z = deg_to_rad(SWING_DEGREES) * sin(_phase)
		set_process(true)
	(_cord.mesh as CylinderMesh).height = cord_len
	_cord.position.y = -cord_len * 0.5
	_shade.position.y = -cord_len


func _process(delta: float) -> void:
	if not is_instance_valid(_pivot):
		return
	_phase = fposmod(_phase + delta * TAU / PERIOD_SECONDS, TAU)
	_pivot.rotation.z = deg_to_rad(SWING_DEGREES) * sin(_phase)


func _build_shade(iron: StandardMaterial3D) -> void:
	var enamel := _finish(Color("#64594A"), 0.38, 0.64)
	_cylinder(_shade, "Socket", 0.05, 0.065, 0.08, 0.04, iron)
	_cylinder(_shade, "Reflector", 0.065, 0.275, 0.10, 0.13, enamel)
	_cylinder(_shade, "RolledLip", 0.28, 0.28, 0.018, 0.18, iron)
	for i in CAGE_BARS:
		var bar := _cylinder(_shade, "Guard%d" % i, 0.009, 0.009, 0.30, 0.33, iron)
		bar.position += Vector3.RIGHT.rotated(Vector3.UP, TAU * i / CAGE_BARS) * CAGE_RADIUS
	for drop in [0.35, 0.48]:
		var hoop := TorusMesh.new()
		hoop.inner_radius = CAGE_RADIUS - 0.012
		hoop.outer_radius = CAGE_RADIUS + 0.012
		_mesh(_shade, "Hoop", hoop, drop, iron)

	var glass := _finish(AMBER, 0.0, 0.42)
	glass.emission_enabled = true
	glass.emission = AMBER
	glass.emission_energy_multiplier = GLASS_EMISSION
	var bulb := CapsuleMesh.new()
	bulb.radius = 0.12
	bulb.height = 0.31
	_mesh(_shade, "FrostedGlass", bulb, BULB_DROP, glass)

	var light := OmniLight3D.new()
	light.name = "WorkLight"
	light.position.y = -BULB_DROP
	light.light_color = AMBER
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_RANGE
	_shade.add_child(light)


func _finish(tint: Color, metal: float, rough: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.metallic = metal
	material.roughness = rough
	return material


func _cylinder(parent: Node3D, title: String, top: float, bottom: float,
		height: float, drop: float, surface: StandardMaterial3D) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = height
	return _mesh(parent, title, cylinder, drop, surface)


func _mesh(parent: Node3D, title: String, shape: Mesh, drop: float,
		surface: StandardMaterial3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = title
	part.mesh = shape
	part.material_override = surface
	part.position.y = -drop
	parent.add_child(part)
	return part
