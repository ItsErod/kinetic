extends CharacterBody3D
## KINETIC firing range practice bot: walks a patrol path, strafes side to side, hops, takes damage and respawns.
## Wiring: instance with new() and add as a child of the range (or of main). Give it a Path3D with
## set_patrol_path(path) or the patrol_path_node export, or leave it pathless to strafe around where it starts.
## It joins groups "range_bots" and "damageable". It builds its own capsule collision and placeholder mesh.
## Damage: take_damage(amount, hit_pos, headshot). Read meta "dead" or is_dead() to skip a downed bot.

signal damaged(bot: Node3D, amount: float, hit_pos: Vector3, headshot: bool, health_left: float)
signal died(bot: Node3D, headshot: bool)
signal respawned(bot: Node3D)

@export var max_health := 100.0
@export var headshot_multiplier := 2.0
@export var respawn_time := 2.5
@export var patrol_path_node: NodePath
@export var patrol_speed := 3.2
## Ping-pong along an open path. Closed curves always loop.
@export var ping_pong := true
@export var strafe_speed := 4.0
@export var strafe_switch_min := 0.6
@export var strafe_switch_max := 1.6
## How far the bot may drift sideways from its path or start point.
@export var strafe_range := 2.5
@export var jump_speed := 7.8
@export var jump_interval_min := 1.5
@export var jump_interval_max := 4.0
@export var gravity := 32.0
@export var height := 1.7
@export var radius := 0.35
## Seed for strafe and jump timing. 0 picks a random seed.
@export var rng_seed := 0

var health := 100.0
var dead := false

var _path: Path3D
var _path_offset := 0.0
var _path_dir := 1.0
var _home := Transform3D.IDENTITY
var _home_set := false
var _strafe_sign := 1.0
var _strafe_timer := 0.0
var _strafe_offset := 0.0
var _jump_timer := 0.0
var _respawn_timer := 0.0
var _flash := 0.0
var _rng := RandomNumberGenerator.new()
var _mesh: MeshInstance3D
var _shape: CollisionShape3D
var _mat: StandardMaterial3D


func _init() -> void:
	add_to_group("range_bots")
	add_to_group("damageable")


func _ready() -> void:
	if rng_seed != 0:
		_rng.seed = rng_seed
	else:
		_rng.randomize()
	health = max_health
	_build_body()
	if _path == null and not patrol_path_node.is_empty():
		var n := get_node_or_null(patrol_path_node)
		if n is Path3D:
			set_patrol_path(n)
	if not _home_set:
		if _has_curve():
			_home = Transform3D(Basis.IDENTITY, _path_point(0.0))
			global_position = _home.origin
		else:
			_home = global_transform
		_home_set = true
	_strafe_timer = _rng.randf_range(strafe_switch_min, strafe_switch_max)
	_jump_timer = _rng.randf_range(jump_interval_min, jump_interval_max)


func _physics_process(delta: float) -> void:
	step(delta)


## Gives the bot a path. snap true (default) moves it to the path start and makes that its respawn point;
## snap false keeps it where it is (bot_nav.gd uses this for routes that start at the bot).
func set_patrol_path(path: Path3D, snap: bool = true) -> void:
	_path = path
	_path_offset = 0.0
	_path_dir = 1.0
	if not snap:
		if not _home_set:
			_home = global_transform if is_inside_tree() else transform
			_home_set = true
		return
	# Before entering the tree the home point is worked out in _ready instead.
	_home_set = false
	if _has_curve() and is_inside_tree() and _path.is_inside_tree():
		_home = Transform3D(Basis.IDENTITY, _path_point(0.0))
		_home_set = true
		global_position = _home.origin


func get_patrol_path() -> Path3D:
	return _path


func is_dead() -> bool:
	return dead


## Applies damage. Headshots multiply it by headshot_multiplier. Returns the damage actually dealt.
func take_damage(amount: float, hit_pos: Vector3 = Vector3.ZERO, headshot: bool = false) -> float:
	if dead or amount <= 0.0:
		return 0.0
	var dealt := amount * (headshot_multiplier if headshot else 1.0)
	dealt = minf(dealt, health)
	health -= dealt
	_flash = 0.12
	damaged.emit(self, dealt, hit_pos, headshot, health)
	if health <= 0.0:
		_die(headshot)
	return dealt


## Brings the bot back at the start of its path (or where it began) with full health.
func respawn() -> void:
	dead = false
	set_meta("dead", false)
	health = max_health
	_path_offset = 0.0
	_path_dir = 1.0
	_strafe_offset = 0.0
	velocity = Vector3.ZERO
	if is_inside_tree():
		global_transform = _home
	else:
		transform = _home
	visible = true
	if _shape:
		_shape.set_deferred("disabled", false)
	respawned.emit(self)


## One movement tick. Called from _physics_process, public so tests can drive it.
func step(delta: float) -> void:
	if delta <= 0.0:
		return
	_update_flash(delta)
	if dead:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			respawn()
		return
	var forward := Vector3.ZERO
	var anchor := _home.origin
	if _has_curve():
		_advance_path(delta)
		anchor = _path_point(_path_offset)
		var ahead := _path_point(_path_offset + 0.25 * _path_dir)
		forward = (ahead - anchor)
		forward.y = 0.0
		forward = forward.normalized() if forward.length() > 0.001 else Vector3.ZERO
	var side := Vector3.UP.cross(forward).normalized() if forward != Vector3.ZERO else _home.basis.x.normalized()
	_strafe_timer -= delta
	if _strafe_timer <= 0.0:
		_strafe_sign = -_strafe_sign
		_strafe_timer = _rng.randf_range(strafe_switch_min, strafe_switch_max)
	_strafe_offset = clampf(_strafe_offset + _strafe_sign * strafe_speed * delta, -strafe_range, strafe_range)
	if absf(_strafe_offset) >= strafe_range:
		_strafe_sign = -signf(_strafe_offset)
	var target := anchor + side * _strafe_offset
	var to_target := target - global_position
	to_target.y = 0.0
	var max_speed := patrol_speed + strafe_speed
	var want := to_target / delta
	if want.length() > max_speed:
		want = want.normalized() * max_speed
	velocity.x = want.x
	velocity.z = want.z
	if is_on_floor():
		_jump_timer -= delta
		if _jump_timer <= 0.0:
			velocity.y = jump_speed
			_jump_timer = _rng.randf_range(jump_interval_min, jump_interval_max)
	else:
		velocity.y -= gravity * delta
	if is_inside_tree():
		move_and_slide()


func _advance_path(delta: float) -> void:
	var length := _path.curve.get_baked_length()
	if length <= 0.0:
		return
	_path_offset += patrol_speed * delta * _path_dir
	if _path.curve.closed or not ping_pong:
		_path_offset = fposmod(_path_offset, length)
	elif _path_offset >= length:
		_path_offset = length - (_path_offset - length)
		_path_dir = -1.0
	elif _path_offset <= 0.0:
		_path_offset = -_path_offset
		_path_dir = 1.0


func _path_point(offset: float) -> Vector3:
	var length := _path.curve.get_baked_length()
	if _path.curve.closed or not ping_pong:
		offset = fposmod(offset, maxf(length, 0.001))
	else:
		offset = clampf(offset, 0.0, length)
	var local := _path.curve.sample_baked(offset)
	return _path.global_transform * local if _path.is_inside_tree() else _path.transform * local


func _has_curve() -> bool:
	return is_instance_valid(_path) and _path.curve != null and _path.curve.point_count >= 2


func _die(headshot: bool) -> void:
	dead = true
	set_meta("dead", true)
	health = 0.0
	velocity = Vector3.ZERO
	_respawn_timer = respawn_time
	visible = false
	if _shape:
		_shape.set_deferred("disabled", true)
	died.emit(self, headshot)


func _update_flash(delta: float) -> void:
	if _mat == null:
		return
	if _flash > 0.0:
		_flash -= delta
	_mat.emission_enabled = _flash > 0.0


func _build_body() -> void:
	if _shape != null:
		return
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = height
	_shape = CollisionShape3D.new()
	_shape.name = "Collision"
	_shape.shape = cap
	_shape.position.y = height * 0.5
	add_child(_shape)
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 2
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.55, 0.57, 0.6)
	_mat.roughness = 0.8
	_mat.emission = Color(1.0, 0.35, 0.2)
	_mat.emission_energy_multiplier = 2.0
	mesh.material = _mat
	_mesh = MeshInstance3D.new()
	_mesh.name = "Body"
	_mesh.mesh = mesh
	_mesh.position.y = height * 0.5
	add_child(_mesh)
