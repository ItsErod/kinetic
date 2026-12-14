## Child of a gun or weapon node; add to group "shell_eject" via code.
extends Node3D

signal casing_landed(position: Vector3)

const POOL_SIZE := 24
const LIFETIME := 4.0
const SIDES_MIN := 2.0
const SIDES_MAX := 3.5
const UP_MIN := 1.5
const UP_MAX := 2.5
const SPIN_MAX := 12.0

var _pool: Array[RigidBody3D] = []
var _idx := 0
var _timers: Array[float] = []
var _active: Array[bool] = []
var _landed: Array[bool] = []
var _headless := false


func _ready() -> void:
	add_to_group("shell_eject")
	_headless = DisplayServer.get_name() == "headless"
	if _headless:
		return
	_build_pool()


func _build_pool() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.65, 0.2)
	mat.metallic = 0.8
	mat.roughness = 0.35

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.012, 0.012, 0.045)

	for i in POOL_SIZE:
		var body := RigidBody3D.new()
		body.collision_layer = 0
		body.collision_mask = 1
		body.mass = 0.005
		body.linear_damp = 0.4
		body.angular_damp = 0.6
		body.freeze = true
		body.visible = false

		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(0.012, 0.012, 0.045)
		col.shape = shape
		body.add_child(col)

		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		visual.material_override = mat
		body.add_child(visual)

		body.position = Vector3.ZERO
		add_child(body)
		_pool.append(body)
		_timers.append(0.0)
		_active.append(false)
		_landed.append(false)


func eject(at: Vector3, right_dir: Vector3, up_dir: Vector3 = Vector3.UP) -> void:
	if _headless or _pool.is_empty():
		return
	var i := _idx
	_idx = (_idx + 1) % _pool.size()
	var body: RigidBody3D = _pool[i]
	body.freeze = false
	body.visible = true
	body.position = at
	body.rotation = Vector3.ZERO
	_active[i] = true
	_landed[i] = false
	_timers[i] = 0.0

	var right := right_dir.normalized()
	var up := up_dir.normalized()
	var fwd := right.cross(up).normalized()
	var side_speed := randf_range(SIDES_MIN, SIDES_MAX)
	var up_speed := randf_range(UP_MIN, UP_MAX)
	var spread := randf_range(0.0, 0.6)
	var vel := right * side_speed + up * up_speed + fwd * spread * randf_range(-1.0, 1.0)
	body.linear_velocity = vel
	body.angular_velocity = Vector3(
		randf_range(-SPIN_MAX, SPIN_MAX),
		randf_range(-SPIN_MAX, SPIN_MAX),
		randf_range(-SPIN_MAX, SPIN_MAX)
	)


func clear() -> void:
	for body in _pool:
		if is_instance_valid(body):
			body.queue_free()
	_pool.clear()
	_timers.clear()
	_active.clear()
	_landed.clear()
	_idx = 0


func _process(delta: float) -> void:
	if _headless:
		return
	for i in _pool.size():
		if not _active[i]:
			continue
		var body: RigidBody3D = _pool[i]
		_timers[i] += delta
		if _timers[i] >= LIFETIME:
			body.visible = false
			body.freeze = true
			body.linear_velocity = Vector3.ZERO
			body.angular_velocity = Vector3.ZERO
			_active[i] = false
			continue
		if not _landed[i] and body.is_on_floor():
			_landed[i] = true
			casing_landed.emit(body.position)
