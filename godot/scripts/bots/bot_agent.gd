extends CharacterBody3D
## Team deathmatch bot body. The brain drives it through set_intent() each frame; this node does
## Quake style movement with the player's Tuning numbers (walk, sprint, jump, crouch only for now),
## health and death, and exposes the same get_anim_state() contract as the player.
## Groups: "bot", "damageable", "game_events". The player's gun calls hit(damage, point) on whatever
## collider its ray touches (no group needed), with the headshot multiplier already applied.
## Third person: if a node in group "soldier_factory" has build_soldier(team), its soldier replaces the
## placeholder body and gets set_anim_state(get_anim_state()) every physics frame.

const Tuning = preload("res://scripts/tuning.gd")
const BotBrain = preload("res://scripts/bots/bot_brain.gd")

const TEAM_RED_COLOR := Color("#ff2a3a")
const TEAM_BLUE_COLOR := Color("#2a7bff")
const HEADSHOT_MULT := 2.0  # same as the gun (Tuning.GUN_HEADSHOT_MULT)
const HEAD_ZONE := 0.32     # top of the body counted as head for hit() headshot reporting (m)
const TURN_SPEED := 12.0    # 1/s, how fast the body yaw eases to the look direction

# Player anim contract signals
signal jumped(runner)
signal landed(runner, impact_speed)
signal slide_started(runner)
signal slide_ended(runner)
signal wall_run_started(runner, side)
signal wall_run_ended(runner, meters)
signal mantle_started(runner)
signal mantled(runner)
signal vault_started(runner)
signal died(runner, killer)
signal respawned(runner)
# Bot specific
signal damaged(runner, amount, hit_pos, headshot, attacker)

@export var team: String = "red"
var max_health: float = 100.0
var health: float = 100.0
var dead := false

# Intent from the brain
var move_dir := Vector3.ZERO
var wants_jump := false
var wants_slide := false
var wants_sprint := true
var look_dir := Vector3.FORWARD
# The brain sets these directly (bots do not aim down sights).
var aiming := false
var firing := false
var reloading := false

var crouched := false
var air_time := 0.0
var look_pitch := 0.0
var turn_rate := 0.0
var last_killer: Node = null

var _collider: CollisionShape3D
var _capsule: CapsuleShape3D
var _placeholder: Node3D
var _soldier: Node3D = null
var _team_mats: Array[StandardMaterial3D] = []
var _was_on_floor := true
var _fall_speed := 0.0
var _jump_buffer := 0.0
var _coyote := 0.0
var _wish_local := Vector2.ZERO
var _last_headshot := false


func _init() -> void:
	add_to_group("bot")
	add_to_group("damageable")
	add_to_group("game_events")


func _ready() -> void:
	_build_collider()
	_build_placeholder()
	_try_attach_soldier()
	set_team(team)
	if get_node_or_null("Brain") == null:
		var brain := BotBrain.new()
		brain.name = "Brain"
		add_child(brain)


# ---------------------------------------------------------------- build

func _build_collider() -> void:
	_capsule = CapsuleShape3D.new()
	_capsule.radius = Tuning.RADIUS
	_capsule.height = Tuning.STAND_HEIGHT
	_collider = CollisionShape3D.new()
	_collider.name = "BodyShape"
	_collider.shape = _capsule
	_collider.position.y = Tuning.STAND_HEIGHT * 0.5
	add_child(_collider)


func _build_placeholder() -> void:
	_placeholder = Node3D.new()
	_placeholder.name = "Placeholder"
	add_child(_placeholder)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.16, 0.17, 0.19)
	body_mat.roughness = 0.8

	var h := Tuning.STAND_HEIGHT
	# Legs
	_add_box(Vector3(0.36, h * 0.46, 0.24), Vector3(0, h * 0.23, 0), body_mat)
	# Torso
	_add_box(Vector3(0.5, h * 0.34, 0.3), Vector3(0, h * 0.63, 0), body_mat)
	# Head
	_add_box(Vector3(0.26, 0.26, 0.28), Vector3(0, h - 0.15, 0), body_mat)
	# Visor (faces -Z, forward)
	_add_box(Vector3(0.22, 0.07, 0.03), Vector3(0, h - 0.13, -0.15), _new_team_mat())
	# Shoulder strips
	_add_box(Vector3(0.06, 0.04, 0.32), Vector3(-0.22, h * 0.79, 0), _new_team_mat())
	_add_box(Vector3(0.06, 0.04, 0.32), Vector3(0.22, h * 0.79, 0), _new_team_mat())


func _add_box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	_placeholder.add_child(mi)
	return mi


func _new_team_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.emission_enabled = true
	m.emission_energy_multiplier = 2.5
	_team_mats.append(m)
	return m


func _try_attach_soldier() -> void:
	if not is_inside_tree():
		return
	var factory := get_tree().get_first_node_in_group("soldier_factory")
	if factory == null or not factory.has_method("build_soldier"):
		return
	var s = factory.call("build_soldier", team)
	if s is Node3D:
		_soldier = s
		add_child(_soldier)
		_placeholder.visible = false


func set_team(t: String) -> void:
	team = t
	set_meta("team", team)
	var c := team_color()
	for m in _team_mats:
		m.albedo_color = c
		m.emission = c
	if _soldier != null and is_instance_valid(_soldier) and "team" in _soldier:
		_soldier.set("team", team)


func team_color() -> Color:
	return TEAM_BLUE_COLOR if team == "blue" else TEAM_RED_COLOR


# ---------------------------------------------------------------- brain interface

func set_intent(p_move_dir: Vector3, p_wants_jump: bool, p_wants_slide: bool, p_look_dir: Vector3) -> void:
	move_dir = Vector3(p_move_dir.x, 0.0, p_move_dir.z)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()
	if p_wants_jump and not wants_jump:
		_jump_buffer = Tuning.JUMP_BUFFER
	wants_jump = p_wants_jump
	wants_slide = p_wants_slide
	if p_look_dir.length_squared() > 0.0001:
		look_dir = p_look_dir.normalized()


# ---------------------------------------------------------------- movement

func _physics_process(delta: float) -> void:
	if dead:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity.y -= Tuning.GRAVITY * delta
		move_and_slide()
		_push_anim()
		return

	_update_look(delta)

	# Crouch while the brain asks to slide (slides come with the parkour chunk).
	_set_crouched(wants_slide or (crouched and not _can_stand()))

	var on_floor := is_on_floor()
	_coyote = Tuning.COYOTE_TIME if on_floor else maxf(_coyote - delta, 0.0)
	_jump_buffer = maxf(_jump_buffer - delta, 0.0)

	var target_speed := Tuning.WALK_SPEED
	if crouched:
		target_speed = Tuning.WALK_SPEED * 0.5
	elif wants_sprint:
		target_speed = Tuning.SPRINT_SPEED
	var wish := move_dir
	var wish_speed := target_speed * wish.length()
	if wish.length_squared() > 0.0:
		wish = wish.normalized()

	if on_floor:
		_apply_friction(Tuning.GROUND_FRICTION, delta)
		_accelerate(wish, wish_speed, Tuning.GROUND_ACCEL, delta)
	else:
		_accelerate(wish, wish_speed, Tuning.AIR_ACCEL, delta)
		velocity.y -= Tuning.GRAVITY * delta

	if _jump_buffer > 0.0 and _coyote > 0.0 and not crouched:
		velocity.y = Tuning.JUMP_SPEED
		_jump_buffer = 0.0
		_coyote = 0.0
		jumped.emit(self)

	_fall_speed = -velocity.y
	move_and_slide()

	var now_floor := is_on_floor()
	if now_floor:
		if not _was_on_floor:
			landed.emit(self, maxf(_fall_speed, 0.0))
		air_time = 0.0
	else:
		air_time += delta
	_was_on_floor = now_floor

	var yaw_basis := Basis(Vector3.UP, rotation.y)
	var local_move := yaw_basis.inverse() * move_dir
	_wish_local = Vector2(local_move.x, local_move.z)
	_push_anim()


func _accelerate(wish_dir: Vector3, wish_speed: float, accel: float, delta: float) -> void:
	if wish_speed <= 0.0:
		return
	var current := Vector3(velocity.x, 0.0, velocity.z).dot(wish_dir)
	var add := wish_speed - current
	if add <= 0.0:
		return
	var step := minf(accel * wish_speed * delta, add)
	velocity.x += wish_dir.x * step
	velocity.z += wish_dir.z * step


func _apply_friction(friction: float, delta: float) -> void:
	var speed := horizontal_speed()
	if speed < 0.001:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var control := maxf(speed, 1.0)
	var new_speed := maxf(speed - control * friction * delta, 0.0)
	var k := new_speed / speed
	velocity.x *= k
	velocity.z *= k


func _update_look(delta: float) -> void:
	var flat := Vector3(look_dir.x, 0.0, look_dir.z)
	var prev_yaw := rotation.y
	if flat.length_squared() > 0.0001:
		var target_yaw := atan2(-flat.x, -flat.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(TURN_SPEED * delta, 0.0, 1.0))
	look_pitch = asin(clampf(look_dir.y, -1.0, 1.0))
	turn_rate = wrapf(rotation.y - prev_yaw, -PI, PI) / delta if delta > 0.0 else 0.0


func _set_crouched(c: bool) -> void:
	if c == crouched:
		return
	crouched = c
	var h := Tuning.CROUCH_HEIGHT if crouched else Tuning.STAND_HEIGHT
	_capsule.height = maxf(h, Tuning.RADIUS * 2.0)
	_collider.position.y = _capsule.height * 0.5
	if _placeholder != null:
		_placeholder.scale.y = h / Tuning.STAND_HEIGHT


func _can_stand() -> bool:
	if not is_inside_tree():
		return true
	var space := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * Tuning.CROUCH_HEIGHT
	var to := global_position + Vector3.UP * (Tuning.STAND_HEIGHT + 0.05)
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.exclude = [get_rid()]
	return space.intersect_ray(q).is_empty()


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func _push_anim() -> void:
	if _soldier != null and is_instance_valid(_soldier) and _soldier.has_method("set_anim_state"):
		_soldier.call("set_anim_state", get_anim_state())


# ---------------------------------------------------------------- anim contract

## Player anim contract: same keys as player.gd get_anim_state().
func get_anim_state() -> Dictionary:
	var on_floor_now := is_on_floor() if is_inside_tree() else true
	var yaw_basis := Basis(Vector3.UP, rotation.y)
	var vel_local: Vector3 = yaw_basis.inverse() * velocity
	var speed := horizontal_speed()
	var sprinting: bool = on_floor_now and not crouched and wants_sprint \
		and speed >= Tuning.ANIM_SPRINT_MIN_SPEED
	return {
		"speed": speed,
		"vel_local": vel_local,
		"wish_local": _wish_local,
		"on_floor": on_floor_now,
		"crouched": crouched,
		"sprinting": sprinting,
		"sliding": false,
		"wallrun_side": 0,
		"mantling": false,
		"mantle_t": 0.0,
		"vaulting": false,
		"air_time": air_time,
		"look_pitch": look_pitch,
		"turn_rate": turn_rate,
		"aiming": aiming,
		"aim_amount": 1.0 if aiming else 0.0,
		"firing": firing,
		"reloading": reloading,
		"inspecting": false,
		"health_ratio": clampf(health / max_health, 0.0, 1.0) if max_health > 0.0 else 0.0,
		"dead": dead,
		"team": team,
	}


# ---------------------------------------------------------------- damage

## Raw damage; a headshot multiplies by HEADSHOT_MULT.
func take_damage(amount: float, hit_pos: Vector3, headshot: bool, attacker: Node) -> void:
	_apply_damage(amount * (HEADSHOT_MULT if headshot else 1.0), hit_pos, headshot, attacker)


## Player gun contract: damage already includes the gun's headshot multiplier.
func hit(damage: float, point: Vector3) -> void:
	var headshot := point.y - global_position.y >= _capsule.height - HEAD_ZONE
	var attacker: Node = null
	if is_inside_tree():
		attacker = get_tree().get_first_node_in_group("player")
	_apply_damage(damage, point, headshot, attacker)


func _apply_damage(amount: float, hit_pos: Vector3, headshot: bool, attacker: Node) -> void:
	if dead or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	_last_headshot = headshot
	damaged.emit(self, amount, hit_pos, headshot, attacker)
	if health <= 0.0:
		_die(attacker)


func _die(killer: Node) -> void:
	dead = true
	last_killer = killer
	firing = false
	aiming = false
	_collider.set_deferred("disabled", true)
	died.emit(self, killer)
	_report_kill(killer)


func _report_kill(killer: Node) -> void:
	if not is_inside_tree():
		return
	var candidates: Array = get_tree().get_nodes_in_group("duet_event_bridge")
	candidates.append_array(get_tree().get_nodes_in_group("game_events"))
	for n in candidates:
		if n == self or not is_instance_valid(n) or n.is_in_group("bot"):
			continue
		if n.has_method("emit_kill"):
			n.call("emit_kill", killer, self, _last_headshot)
			return
		if n.has_method("report_kill"):
			n.call("report_kill", killer, self, _last_headshot)
			return
		if n.has_signal("kill"):
			n.emit_signal("kill", killer, self, _last_headshot)
			return


func respawn(at: Vector3) -> void:
	global_position = at
	velocity = Vector3.ZERO
	health = max_health
	dead = false
	last_killer = null
	air_time = 0.0
	_jump_buffer = 0.0
	_set_crouched(false)
	_collider.set_deferred("disabled", false)
	respawned.emit(self)
