extends Area3D

signal picked_up(body: Node3D)

const HEAL_AMOUNT := 25
const DEFAULT_MAX_HEALTH := 100
const RESPAWN_TIME := 20.0
const CRATE_SIZE := Vector3(0.7, 0.45, 0.45)
const SENSOR_SIZE := Vector3(1.2, 1.2, 1.2)
const PAINT := Color(0.82, 0.82, 0.80)
const TEAM_RED := Color(0.6, 0.12, 0.12)
const STEEL := Color(0.19, 0.18, 0.17)
const AMBER := Color(1.0, 0.72, 0.35)
const LIGHT_ENERGY := 0.7
const LIGHT_RANGE := 3.5
const LIGHT_HEIGHT := 0.75

var crate: MeshInstance3D
var light: OmniLight3D
var respawn_timer: Timer
var available := true

func _ready() -> void:
	add_to_group("pickup")
	add_to_group("health_pickup")
	set_meta("surface", "metal_painted")

	var center := Vector3.UP * CRATE_SIZE.y * 0.5
	crate = _box(CRATE_SIZE, center, PAINT)
	# Face the hub approach along negative Z.
	var front := center + Vector3.FORWARD * CRATE_SIZE.z * 0.5
	_box(Vector3(0.28, 0.09, 0.012), front, TEAM_RED)
	_box(Vector3(0.09, 0.28, 0.014), front, TEAM_RED)
	for side in [-1.0, 1.0]:
		var grip := Vector3(side * 0.24, CRATE_SIZE.y + 0.055, 0.0)
		_box(Vector3(0.035, 0.03, 0.24), grip, STEEL)
		for end in [-0.10, 0.10]:
			_box(Vector3(0.035, 0.05, 0.035), grip + Vector3(0.0, -0.03, end), STEEL)

	light = OmniLight3D.new()
	light.light_color = AMBER
	light.light_energy = LIGHT_ENERGY
	light.omni_range = LIGHT_RANGE
	light.shadow_enabled = false
	light.position.y = LIGHT_HEIGHT
	add_child(light)

	var shape := BoxShape3D.new()
	shape.size = SENSOR_SIZE
	var sensor := CollisionShape3D.new()
	sensor.shape = shape
	sensor.position.y = SENSOR_SIZE.y * 0.5
	add_child(sensor)

	respawn_timer = Timer.new()
	respawn_timer.wait_time = RESPAWN_TIME
	respawn_timer.one_shot = true
	respawn_timer.timeout.connect(_on_timer_timeout)
	add_child(respawn_timer)
	body_entered.connect(_on_body_entered)
	print("Health pickup ready")

func _box(size: Vector3, offset: Vector3, color: Color) -> MeshInstance3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	material.metallic = 0.8 if color == STEEL else 0.15
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = offset
	add_child(part)
	return part

func _on_body_entered(body: Node3D) -> void:
	if not available or body == null or not body.is_in_group("player"):
		return
	if body.has_method("heal"):
		body.call("heal", HEAL_AMOUNT)
	elif "health" in body:
		var cap = body.max_health if "max_health" in body else DEFAULT_MAX_HEALTH
		body.health = min(body.health + HEAL_AMOUNT, cap)
	else:
		return

	available = false
	hide()
	respawn_timer.start()
	print("PICKUP health")
	picked_up.emit(body)

func _on_timer_timeout() -> void:
	available = true
	show()

static func self_test() -> bool:
	var pickup := new()
	pickup._ready()
	var ok := pickup.crate.mesh is BoxMesh and pickup.light is OmniLight3D
	pickup.free()
	return ok
