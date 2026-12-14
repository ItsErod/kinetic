extends Area3D

signal picked_up(body: Node3D)

const RESPAWN_TIME := 15.0
const SPIN_SPEED := 0.8
const BOB_HEIGHT := 0.06
const BOB_PERIOD := 1.5
const BASE_HEIGHT := 0.85
const PLINTH_SIZE := Vector3(1.0, 0.25, 0.6)
const SENSOR_SIZE := Vector3(1.2, 1.5, 1.0)
const STRIP_WIDTH := 0.015
const WARM_WHITE := Color(0.9, 0.85, 0.7)
const STRIP_ENERGY := 1.5
const LIGHT_ENERGY := 0.8
const LIGHT_RANGE := 4.0
const LIGHT_HEIGHT := 1.45

var plinth: MeshInstance3D
var weapon: Node3D
var light: OmniLight3D
var respawn_timer: Timer
var available := true
var anim_time := 0.0

func _ready() -> void:
	add_to_group("pickup")
	_build_plinth()
	_build_weapon()

	light = OmniLight3D.new()
	light.light_color = WARM_WHITE
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_RANGE
	light.shadow_enabled = false
	light.position.y = LIGHT_HEIGHT
	add_child(light)

	var box := BoxShape3D.new()
	box.size = SENSOR_SIZE
	var sensor := CollisionShape3D.new()
	sensor.shape = box
	sensor.position.y = SENSOR_SIZE.y * 0.5
	add_child(sensor)

	respawn_timer = Timer.new()
	respawn_timer.wait_time = RESPAWN_TIME
	respawn_timer.one_shot = true
	respawn_timer.timeout.connect(_on_timer_timeout)
	add_child(respawn_timer)
	body_entered.connect(_on_body_entered)
	print("Weapon pickup ready")

func _build_plinth() -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.16, 0.16, 0.17)
	steel.metallic = 0.8
	steel.roughness = 0.5
	plinth = _box(self, PLINTH_SIZE, Vector3.UP * PLINTH_SIZE.y * 0.5, steel)
	plinth.name = "Plinth"
	plinth.set_meta("surface", "gunmetal")

	var strip := StandardMaterial3D.new()
	strip.albedo_color = WARM_WHITE
	strip.emission_enabled = true
	strip.emission = WARM_WHITE
	strip.emission_energy_multiplier = STRIP_ENERGY
	var w := STRIP_WIDTH
	var y := (PLINTH_SIZE.y + w) * 0.5
	for side in [-1.0, 1.0]:
		var x: float = side * (PLINTH_SIZE.x - w) * 0.5
		var z: float = side * (PLINTH_SIZE.z - w) * 0.5
		_box(plinth, Vector3(PLINTH_SIZE.x, w, w), Vector3(0, y, z), strip)
		_box(plinth, Vector3(w, w, PLINTH_SIZE.z - 2 * w), Vector3(x, y, 0), strip)

func _build_weapon() -> void:
	weapon = Node3D.new()
	weapon.name = "Weapon"
	weapon.position.y = BASE_HEIGHT
	add_child(weapon)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.23, 0.23, 0.24)
	metal.metallic = 0.65
	metal.roughness = 0.45
	_box(weapon, Vector3(0.44, 0.15, 0.105), Vector3.ZERO, metal)
	var stock := _box(weapon, Vector3(0.26, 0.11, 0.085), Vector3(-0.34, -0.04, 0), metal)
	stock.rotation.z = deg_to_rad(12.0)
	_box(weapon, Vector3(0.26, 0.045, 0.045), Vector3(0.35, 0.035, 0), metal)

func _box(parent: Node3D, size: Vector3, offset: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = offset
	parent.add_child(part)
	return part

func _process(delta: float) -> void:
	if not available:
		return
	anim_time = fmod(anim_time + delta, BOB_PERIOD)
	weapon.position.y = BASE_HEIGHT + BOB_HEIGHT * sin(TAU * anim_time / BOB_PERIOD)
	weapon.rotate_y(SPIN_SPEED * delta)

func _on_body_entered(body: Node3D) -> void:
	if not available or body == null or not body.is_in_group("player"):
		return
	available = false
	weapon.hide()
	light.hide()
	respawn_timer.start()
	print("PICKUP weapon")
	picked_up.emit(body)

func _on_timer_timeout() -> void:
	available = true
	weapon.show()
	light.show()

static func self_test() -> bool:
	var pickup := new()
	pickup._ready()
	var ok := pickup.plinth is MeshInstance3D and pickup.light is OmniLight3D
	pickup.free()
	return ok
