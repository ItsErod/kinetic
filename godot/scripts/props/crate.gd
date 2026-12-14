extends StaticBody3D

const HITS_TO_BREAK := 3
const SHIFT := 0.02
const RETURN_TIME := 0.10
const CHUNK_COUNT := 6
const CHUNK_SIZE := 0.15
const CHUNK_LIFETIME := 4.0
const SPAWN_RADIUS := 0.27
const IMPULSE_MIN := 1.4
const IMPULSE_MAX := 2.8
const LIFT := 1.2
const CENTER := Vector3.UP * 0.5

var _hits := 0
var _visuals: Node3D
var _shake: Tween
var _wood := StandardMaterial3D.new()


func _ready() -> void:
	add_to_group("crate")
	add_to_group("damageable")
	set_meta("surface", "wood_pallet")
	_visuals = Node3D.new()
	add_child(_visuals)
	_wood.albedo_color = Color(0.30, 0.24, 0.20)
	_wood.roughness = 0.85
	_box(_visuals, Vector3.ONE, CENTER, _wood)
	_collision(self, Vector3.ONE, CENTER)

	# Slightly uneven boards leave narrow seams on all four faces.
	var faded := StandardMaterial3D.new()
	faded.albedo_color = Color(0.35, 0.29, 0.23)
	faded.roughness = 0.9
	for i in range(5):
		var offset := i * 0.2 - 0.4
		var board := faded if i % 2 else _wood
		_box(_visuals, Vector3(0.193, 1.003, 1.012), Vector3(offset, 0.5015, 0), board)
		_box(_visuals, Vector3(1.012, 1, 0.193), Vector3(0, 0.5, offset), board)

	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.15, 0.15, 0.16)
	steel.metallic = 0.8
	steel.roughness = 0.5
	for x in [-0.47, 0.47]:
		for z in [-0.47, 0.47]:
			_box(_visuals, Vector3(0.1, 1.01, 0.1), Vector3(x, 0.505, z), steel)
	for height in [0.19, 0.81]:
		_box(_visuals, Vector3(1.05, 0.075, 1.05), Vector3(0, height, 0), steel)
	print("Crate ready")


func _box(parent: Node3D, size: Vector3, offset: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = offset
	parent.add_child(part)


func _collision(body: PhysicsBody3D, size: Vector3, offset: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = offset
	body.add_child(collider)


func hit(damage: float = 1.0, _point: Vector3 = Vector3.ZERO) -> void:
	take_hit(damage)


func apply_damage(damage: float, _source = null) -> void:
	take_hit(damage)


@warning_ignore("unused_parameter")
func take_hit(damage: float = 1.0) -> void:
	if is_queued_for_deletion():
		return
	_hits += 1
	if _hits >= HITS_TO_BREAK:
		if is_inside_tree() and get_parent() != null:
			_scatter()
		queue_free()
	elif is_inside_tree():
		if _shake != null:
			_shake.kill()
		_visuals.position = Vector3.RIGHT * (SHIFT if _hits == 1 else -SHIFT)
		_shake = create_tween()
		_shake.tween_property(_visuals, "position", Vector3.ZERO, RETURN_TIME)


func _scatter() -> void:
	var size := Vector3.ONE * CHUNK_SIZE
	var start := randf_range(0.0, TAU)
	for i in range(CHUNK_COUNT):
		var angle := start + TAU * i / CHUNK_COUNT
		var outward := Vector3(cos(angle), 0, sin(angle))
		var chunk := RigidBody3D.new()
		_box(chunk, size, Vector3.ZERO, _wood)
		_collision(chunk, size, Vector3.ZERO)
		get_parent().add_child(chunk)
		chunk.global_position = to_global(CENTER) + outward * SPAWN_RADIUS
		var impulse := outward * randf_range(IMPULSE_MIN, IMPULSE_MAX)
		chunk.apply_impulse(impulse + Vector3.UP * LIFT, Vector3.UP * CHUNK_SIZE * 0.5)
		get_tree().create_timer(CHUNK_LIFETIME).timeout.connect(chunk.queue_free)


static func self_test() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var holder := Node3D.new()
	tree.root.add_child(holder)
	var crate := new()
	holder.add_child(crate)
	crate.take_hit()
	crate.take_hit()
	var intact := not crate.is_queued_for_deletion()
	crate.take_hit()
	var passed := intact and crate.is_queued_for_deletion() and holder.get_child_count() == CHUNK_COUNT + 1
	holder.queue_free()
	return passed
