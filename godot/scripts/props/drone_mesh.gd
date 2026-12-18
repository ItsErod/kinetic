extends Node3D
## DroneMesh keeps the navigation origin steady while the assembly hovers.

const HOVER_HEIGHT := 0.05
const HOVER_PERIOD := 2.4
const ROTOR_SPEED := TAU * 4.5
const ROTOR_OFFSET := Vector3(0.16, 0.018, 0.13)
const RING_RADIUS := 0.09
const RING_THICKNESS := 0.013
const LIGHT_ENERGY := 0.6
const LIGHT_RANGE := 3.0
const AMBER := Color(1.0, 0.78, 0.5)
const LAMP_EMISSION := 1.6
const METALLIC := 0.48
const ROUGHNESS := 0.64
const LENS_ROUGHNESS := 0.12

var _assembly: Node3D
var _rotors: Array[Node3D] = []
var _phase := 0.0


func _ready() -> void:
	build()


func build() -> void:
	if is_instance_valid(_assembly):
		return
	add_to_group("hub_drone_mesh")
	_assembly = Node3D.new()
	_assembly.name = "Assembly"
	add_child(_assembly)
	_rotors.clear()

	var casing := _metal(Color("343532"))
	var steel := _metal(Color("666966"))
	var bronze := _metal(Color("786652"))
	var glass := _metal(Color("14191a"))
	glass.roughness = LENS_ROUGHNESS
	_box(_assembly, "Hull", Vector3(0.17, 0.07, 0.24), Vector3.ZERO, casing)
	_box(_assembly, "Cover", Vector3(0.15, 0.014, 0.21), Vector3(0, 0.042, 0), steel)
	_box(_assembly, "Belly", Vector3(0.14, 0.018, 0.2), Vector3(0, -0.044, 0), bronze)
	_box(_assembly, "Camera", Vector3(0.068, 0.055, 0.048), Vector3(0, -0.03, -0.12), steel)
	var lens := SphereMesh.new()
	lens.radius = 0.021
	lens.height = lens.radius * 2.0
	_part(_assembly, "Lens", lens, Vector3(0, -0.036, -0.144), glass)

	var ring := TorusMesh.new()
	ring.inner_radius = RING_RADIUS - RING_THICKNESS
	ring.outer_radius = RING_RADIUS
	for x in [-1, 1]:
		for z in [-1, 1]:
			var offset := ROTOR_OFFSET * Vector3(x, 1, z)
			var arm := _box(_assembly, "Arm", Vector3(0.03, 0.016, offset.length()),
					Vector3(offset.x * 0.5, 0, offset.z * 0.5), casing)
			arm.rotation.y = atan2(offset.x, offset.z)
			var rotor := _part(_assembly, "Rotor%d" % _rotors.size(), ring, offset, steel)
			_rotors.append(rotor)
			_box(rotor, "Blade", Vector3(0.158, 0.006, 0.022), Vector3.ZERO, bronze)
			_box(rotor, "Hub", Vector3(0.03, 0.028, 0.03), Vector3.ZERO, casing)

	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color("b07a38")
	lamp.emission_enabled = true
	lamp.emission = AMBER
	lamp.emission_energy_multiplier = LAMP_EMISSION
	_box(_assembly, "Lamp", Vector3(0.074, 0.012, 0.042), Vector3(0, -0.059, 0), lamp)
	var light := OmniLight3D.new()
	light.name = "WorkLight"
	light.position.y = -0.075
	light.light_color = AMBER
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_RANGE
	_assembly.add_child(light)


func _process(delta: float) -> void:
	_animate(delta)


func hover(delta: float) -> void:
	# A hub controller calling hover takes over the animation clock.
	set_process(false)
	_animate(delta)


func _animate(delta: float) -> void:
	if not is_instance_valid(_assembly):
		return
	_phase = fposmod(_phase + delta * TAU / HOVER_PERIOD, TAU)
	_assembly.position.y = sin(_phase) * HOVER_HEIGHT
	for i in _rotors.size():
		if is_instance_valid(_rotors[i]):
			var direction := 1.0 if i == 0 or i == 3 else -1.0
			_rotors[i].rotate_y(direction * ROTOR_SPEED * delta)


func _metal(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = METALLIC
	material.roughness = ROUGHNESS
	return material


func _box(parent: Node3D, label: String, size: Vector3, at: Vector3,
		material: StandardMaterial3D) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _part(parent, label, box, at, material)


func _part(parent: Node3D, label: String, mesh: Mesh, at: Vector3,
		material: StandardMaterial3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.position = at
	part.material_override = material
	parent.add_child(part)
	return part
