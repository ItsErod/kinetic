extends Node3D

const LEAF_SIZE := Vector3(2.6, 3.2, 0.2)
const LIFT := 3.0
const SLIDE_TIME := 0.6
const CLOSE_DELAY := 1.5
const SENSOR_RADIUS := 3.5
const MAX_SATURATION := 0.35
const CLOSED_COLOR := Color(0.9, 0.6, 0.2)
const OPEN_COLOR := Color(1.0, 0.93, 0.81)

var _leaf: StaticBody3D
var _area: Area3D
var _lamp: StandardMaterial3D
var _timer: Timer
var _motion: Tween
var _occupants: Dictionary[Node3D, bool] = {}

func _ready() -> void:
	add_to_group("door")
	var steel := _material(Color(0.16, 0.16, 0.17), 0.8, 0.5)
	var paint := _material(Color(0.30, 0.31, 0.27), 0.3, 0.55)
	var stripe := _material(Color(0.75, 0.55, 0.2), 0.0, 0.7)
	for x in [-1.45, 1.45]:
		_solid("Post", Vector3(x, 1.6, 0), Vector3(0.3, 3.2, 0.48), steel)
	_box(self, Vector3(0, 3.4, 0), Vector3(3.2, 0.4, 0.48), steel)
	_box(self, Vector3(0, 0, 0), Vector3(2.6, 0.04, 0.48), steel)
	_leaf = _solid("Leaf", Vector3.UP * LEAF_SIZE.y / 2.0, LEAF_SIZE, paint)
	for y in [-1.31, -0.28, 0.28, 1.31]:
		_box(_leaf, Vector3(0, y, 0), Vector3(2.56, 0.12, 0.29), steel)
	for i in range(6):
		var mark := _box(_leaf, Vector3((i - 2.5) * 0.4, 0, 0), Vector3(0.19, 0.42, 0.21), stripe)
		mark.rotation.z = deg_to_rad(-30.0)
	# Exposed steel along the edges of the painted panels.
	for point in [Vector2(-1.24, 1.22), Vector2(-1.17, 1.20), Vector2(1.21, -1.23),
			Vector2(1.26, -1.21), Vector2(-0.87, -0.36), Vector2(0.65, 0.35)]:
		_box(_leaf, Vector3(point.x, point.y, 0), Vector3(0.08, 0.024, 0.204), steel)
	_lamp = _material(CLOSED_COLOR, 0.0, 0.5)
	_lamp.emission_enabled = true
	_lamp.emission = _lamp.albedo_color
	_box(self, Vector3(0, 3.4, 0), Vector3(0.46, 0.11, 0.52), _lamp)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = CLOSE_DELAY
	_timer.timeout.connect(_slide.bind(false))
	add_child(_timer)
	_area = Area3D.new()
	_area.name = "Trigger"
	_area.collision_mask = 0xffffffff
	var sphere := SphereShape3D.new()
	sphere.radius = SENSOR_RADIUS
	var sensor := CollisionShape3D.new()
	sensor.shape = sphere
	_area.add_child(sensor)
	_area.body_entered.connect(_entered)
	_area.body_exited.connect(_exited)
	add_child(_area)
	print("Blast door ready")

func _muted(color: Color) -> Color:
	color.s = minf(color.s, MAX_SATURATION)
	return color

func _material(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _muted(color)
	mat.metallic = metal
	mat.roughness = rough
	return mat

func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	part.set_meta("surface", "metal_painted")
	parent.add_child(part)
	return part

func _solid(label: String, pos: Vector3, size: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	body.set_meta("surface", "metal_painted")
	_box(body, Vector3.ZERO, size, mat)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body, true)
	return body

func _entered(body: Node3D) -> void:
	if not (body.is_in_group("player") or body.is_in_group("bot")):
		return
	_occupants[body] = true
	if _timer.is_stopped() and _occupants.size() == 1:
		_slide(true)
	_timer.stop()

func _exited(body: Node3D) -> void:
	if _occupants.erase(body) and _occupants.is_empty():
		_timer.start()

func _slide(open: bool) -> void:
	if _motion and _motion.is_valid():
		_motion.kill()
	_lamp.albedo_color = OPEN_COLOR if open else _muted(CLOSED_COLOR)
	_lamp.emission = _lamp.albedo_color
	var target := LEAF_SIZE.y / 2.0 + (LIFT if open else 0.0)
	_motion = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_motion.tween_property(_leaf, "position:y", target, SLIDE_TIME)

static func self_test() -> bool:
	var door := new()
	door._ready()
	var ok := door._leaf is StaticBody3D and door._area is Area3D
	door.free()
	return ok
