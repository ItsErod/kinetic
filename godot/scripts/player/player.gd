extends CharacterBody3D
## First person player body. Quake style ground and air movement, with ability scripts
## (mantle, wallrun, slide) that may take over movement for a frame.

const Tuning = preload("res://scripts/tuning.gd")
const QuietMode = preload("res://scripts/debug/quiet_mode.gd")

# Player anim contract signals (owner is also in group "game_events").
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
## Every hit that lands. from_position is the attacker position, or Vector3.ZERO when unknown.
signal damage_taken(amount, from_position)

const HEALTH_COMPONENT_PATH := "res://scripts/combat/health_component.gd"

const ABILITY_PATHS := [
	"res://scripts/player/abilities/vault.gd",
	"res://scripts/player/abilities/mantle.gd",
	"res://scripts/player/abilities/wallrun.gd",
	"res://scripts/player/abilities/slide.gd",
]

var shape_node: CollisionShape3D
var capsule: CapsuleShape3D
var head := Node3D.new()
var camera: Camera3D
var abilities: Array = []
var zipline_ride: Node = null

# Body attachment (code-made soldier / first person body live under BodyRoot).
var body_root: Node3D
var head_socket: Node3D
var _body: Node3D = null
var _body_first_person := false
var _third_person_debug := false

var wish_dir := Vector3.ZERO
var camera_roll := 0.0
var crouched := false
var coyote := 0.0
var jump_buffer := 0.0
var target_eye := Tuning.EYE_STAND
var mouse_sensitivity := Tuning.MOUSE_SENSITIVITY

# Feel: landing dip spring (positive = head lower), fov kick, eye height without dip.
var base_fov := Tuning.BASE_FOV
var land_dip := 0.0
var land_dip_vel := 0.0
var eye_height := Tuning.EYE_STAND
var _fov_written := Tuning.BASE_FOV
# Extra fov added on top of the sprint kick by abilities (wall run widens it).
var fov_offset := 0.0
var _was_on_floor := true
var _fall_speed := 0.0

# Anim state tracking
var wish_input := Vector2.ZERO
var air_time := 0.0
var turn_rate := 0.0
var _impact_speed := 0.0
var _last_yaw := 0.0

# Player health (mirrors the HealthComponent child when present)
var health: float = Tuning.PLAYER_MAX_HEALTH
var max_health: float = Tuning.PLAYER_MAX_HEALTH
var armor: float = Tuning.PLAYER_MAX_ARMOR
var dead := false
var killer: Node = null
var health_component: Node = null
var _since_hit := 1000.0
var _dead_time := 0.0
var _death_pitch := 0.0
var _death_roll := 0.0
var _death_eye := Tuning.EYE_STAND


func _ready() -> void:
	add_to_group("player")
	add_to_group("game_events")
	add_to_group("damageable")
	_setup_health()

	capsule = CapsuleShape3D.new()
	capsule.radius = Tuning.RADIUS
	capsule.height = Tuning.STAND_HEIGHT
	shape_node = CollisionShape3D.new()
	shape_node.shape = capsule
	shape_node.position.y = capsule.height / 2.0
	add_child(shape_node)

	head.name = "Head"
	head.position.y = Tuning.EYE_STAND
	add_child(head)

	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = base_fov
	_fov_written = base_fov
	camera.near = 0.05
	camera.add_to_group("player_camera")
	head.add_child(camera)
	camera.current = true
	_apply_camera_cull_mask()

	body_root = Node3D.new()
	body_root.name = "BodyRoot"
	add_child(body_root)

	head_socket = Node3D.new()
	head_socket.name = "HeadSocket"
	head.add_child(head_socket)

	var spawns := get_tree().get_nodes_in_group("player_spawn")
	if spawns.size() > 0 and spawns[0] is Node3D:
		global_transform = (spawns[0] as Node3D).global_transform

	QuietMode.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_last_yaw = rotation.y

	for path in ABILITY_PATHS:
		if ResourceLoader.exists(path):
			var script = load(path)
			if script == null:
				continue
			var ability = script.new()
			if ability == null:
				continue
			if ability is Node:
				add_child(ability)
			abilities.append(ability)
	if ResourceLoader.exists("res://scripts/player/abilities/zipline_ride.gd"):
		zipline_ride = load("res://scripts/player/abilities/zipline_ride.gd").new()
		add_child(zipline_ride)


func _unhandled_input(event: InputEvent) -> void:
	if QuietMode.is_quiet() or dead:
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		rotate_y(-motion.relative.x * mouse_sensitivity)
		head.rotation.x = clamp(
			head.rotation.x - motion.relative.y * mouse_sensitivity,
			deg_to_rad(-89.0),
			deg_to_rad(89.0)
		)


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


## Consumes a buffered jump press. announce = false when the press is not a real jump
## (for example a wall run latch clearing the buffer).
func consume_jump(announce: bool = true) -> bool:
	if jump_buffer > 0.0:
		jump_buffer = 0.0
		coyote = 0.0
		if announce:
			jumped.emit(self)
		return true
	return false


func set_crouched(on: bool) -> void:
	crouched = on
	if capsule == null:
		return
	capsule.height = Tuning.CROUCH_HEIGHT if on else Tuning.STAND_HEIGHT
	if shape_node != null:
		shape_node.position.y = capsule.height / 2.0
	target_eye = Tuning.EYE_SLIDE if on else Tuning.EYE_STAND


static func _layer_bit(layer: int) -> int:
	return 1 << (layer - 1)


## Player camera sees everything except the third person body layer,
## unless the third person debug view is on.
func _apply_camera_cull_mask() -> void:
	if camera == null:
		return
	var all_layers: int = (1 << 20) - 1
	var mask: int = all_layers & ~_layer_bit(Tuning.BODY_LAYER_THIRD_PERSON)
	if _third_person_debug:
		mask = all_layers
	camera.cull_mask = mask


func _set_layers_recursive(node: Node, layers: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = layers
	for child in node.get_children():
		_set_layers_recursive(child, layers)


## Attaches a body visual under BodyRoot. first_person bodies render only to the
## player camera (layer 19), third person bodies to every other camera (layer 20).
func attach_body(node: Node3D, first_person: bool) -> void:
	if node == null:
		return
	if _body != null and _body != node:
		detach_body()
	if body_root == null:
		return
	var parent := node.get_parent()
	if parent != body_root:
		if parent != null:
			parent.remove_child(node)
		body_root.add_child(node)
	_body = node
	_body_first_person = first_person
	var layer: int = Tuning.BODY_LAYER_FIRST_PERSON if first_person else Tuning.BODY_LAYER_THIRD_PERSON
	_set_layers_recursive(node, _layer_bit(layer))


## Removes and frees the attached body, if any.
func detach_body() -> void:
	if _body == null:
		return
	if is_instance_valid(_body):
		var parent := _body.get_parent()
		if parent != null:
			parent.remove_child(_body)
		_body.queue_free()
	_body = null
	_body_first_person = false


func get_body() -> Node3D:
	if _body != null and not is_instance_valid(_body):
		_body = null
	return _body


## Debug view for the anim viewer: camera pulled back and up, third person body visible.
func set_third_person_debug(on: bool) -> void:
	_third_person_debug = on
	if camera != null:
		if on:
			# The raise is applied to head.position.y in _physics_process (camera y is owned by the bob fx).
			camera.position = Vector3(0.0, 0.0, Tuning.BODY_DEBUG_CAM_BACK)
		else:
			camera.position = Vector3.ZERO
	_apply_camera_cull_mask()


## Lets a settings menu change the base fov; the sprint kick is added on top.
func set_base_fov(value: float) -> void:
	base_fov = value
	if camera != null:
		camera.fov = value
		_fov_written = value


## Pushes the head down by an amount scaled by the impact speed, then springs back.
func apply_land_dip(fall_speed: float) -> void:
	if fall_speed < Tuning.LAND_DIP_MIN_SPEED:
		return
	var amount: float = min(fall_speed * Tuning.LAND_DIP_SCALE, Tuning.LAND_DIP_MAX)
	# Critically damped spring: an impulse v peaks at v / (k * e), so scale by k * e.
	land_dip_vel += amount * Tuning.LAND_DIP_RETURN * exp(1.0)


func _update_land_dip(delta: float) -> void:
	var k: float = Tuning.LAND_DIP_RETURN
	var accel: float = -k * k * land_dip - 2.0 * k * land_dip_vel
	land_dip_vel += accel * delta
	land_dip += land_dip_vel * delta
	if land_dip > Tuning.LAND_DIP_MAX:
		land_dip = Tuning.LAND_DIP_MAX
		land_dip_vel = min(land_dip_vel, 0.0)
	elif land_dip < 0.0 and land_dip_vel < 0.0 and absf(land_dip) < 0.0005:
		land_dip = 0.0
		land_dip_vel = 0.0


func _update_fov(delta: float) -> void:
	if camera == null:
		return
	# Someone else (settings menu) wrote the fov: adopt it as the new base.
	if absf(camera.fov - _fov_written) > 0.01:
		base_fov = camera.fov
		_fov_written = camera.fov
	var span: float = Tuning.SLIDE_HOP_MAX_SPEED - Tuning.SPRINT_SPEED
	var u := 0.0
	if span > 0.0001:
		u = clampf((horizontal_speed() - Tuning.SPRINT_SPEED) / span, 0.0, 1.0)
	var target_fov: float = base_fov + Tuning.SPRINT_FOV_KICK * u + fov_offset
	var w: float = 1.0 - exp(-Tuning.FOV_SMOOTH * delta)
	camera.fov = lerp(camera.fov, target_fov, w)
	_fov_written = camera.fov


func _physics_process(delta: float) -> void:
	if dead:
		_dead_process(delta)
		return
	_regen(delta)

	# Timers
	if Input.is_action_just_pressed("jump"):
		jump_buffer = Tuning.JUMP_BUFFER
	jump_buffer = max(jump_buffer - delta, 0.0)
	coyote = max(coyote - delta, 0.0)
	if is_on_floor():
		coyote = Tuning.COYOTE_TIME

	# Wish direction, flat and relative to body yaw
	var input_x := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var input_z := Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	var basis_flat := Basis(Vector3.UP, rotation.y)
	var dir := basis_flat * Vector3(input_x, 0.0, input_z)
	dir.y = 0.0
	wish_dir = dir.normalized() if dir.length_squared() > 0.0001 else Vector3.ZERO
	wish_input = Vector2(input_x, input_z)

	var handled: bool = zipline_ride != null and zipline_ride.physics(self, delta)
	for a in abilities:
		if handled:
			break
		if a != null and a.has_method("physics") and a.physics(self, delta):
			handled = true
			break

	if not handled:
		_normal_move(delta)

	# Landing detection: remember the fall speed while airborne, dip on touchdown.
	var on_floor_now := is_on_floor()
	if on_floor_now and not _was_on_floor:
		apply_land_dip(_fall_speed)
		landed.emit(self, _impact_speed)
		if _impact_speed > Tuning.PLAYER_FALL_DAMAGE_SPEED:
			take_damage((_impact_speed - Tuning.PLAYER_FALL_DAMAGE_SPEED) * Tuning.PLAYER_FALL_DAMAGE_PER_MS, global_position)
	if not on_floor_now:
		_fall_speed = max(-velocity.y, 0.0)
		_impact_speed = absf(velocity.y)
		air_time += delta
	else:
		air_time = 0.0
	_was_on_floor = on_floor_now

	# Yaw turn rate for animation (radians per second).
	if delta > 0.0:
		turn_rate = wrapf(rotation.y - _last_yaw, -PI, PI) / delta
	_last_yaw = rotation.y

	if camera != null:
		camera.rotation.z = lerp(camera.rotation.z, camera_roll, clamp(Tuning.CAMERA_ROLL_RATE * delta, 0.0, 1.0))
	_update_land_dip(delta)
	eye_height = lerp(eye_height, target_eye, clamp(Tuning.EYE_LERP_RATE * delta, 0.0, 1.0))
	head.position.y = eye_height - land_dip
	if _third_person_debug:
		head.position.y += Tuning.BODY_DEBUG_CAM_UP
	_update_fov(delta)


# ---------------------------------------------------------------- Player health

func _setup_health() -> void:
	max_health = Tuning.PLAYER_MAX_HEALTH
	health = max_health
	armor = Tuning.PLAYER_MAX_ARMOR
	if not ResourceLoader.exists(HEALTH_COMPONENT_PATH):
		return
	var script = load(HEALTH_COMPONENT_PATH)
	if script == null:
		return
	var hc = script.new()
	if not (hc is Node):
		return
	hc.name = "Health"
	if "max_health" in hc:
		hc.set("max_health", Tuning.PLAYER_MAX_HEALTH)
	if "max_armor" in hc:
		hc.set("max_armor", Tuning.PLAYER_MAX_ARMOR)
	if "armor_absorb" in hc:
		hc.set("armor_absorb", Tuning.PLAYER_ARMOR_ABSORB)
	if "regen_delay" in hc:
		hc.set("regen_delay", INF)  # the player drives its own regen (25 hp/s after 5 s)
	health_component = hc
	add_child(hc)
	_sync_health()


func _sync_health() -> void:
	if health_component == null or not is_instance_valid(health_component):
		return
	if "health" in health_component:
		health = float(health_component.get("health"))
	if "max_health" in health_component:
		max_health = float(health_component.get("max_health"))
	if "armor" in health_component:
		armor = float(health_component.get("armor"))


func _spawn_system() -> Node:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group("spawn_system")


## Applies a hit and returns the damage actually taken (health plus armor lost).
func take_damage(amount: float, hit_pos: Vector3 = Vector3.ZERO, headshot: bool = false, attacker: Node = null) -> float:
	if dead or amount <= 0.0:
		return 0.0
	var ss := _spawn_system()
	if ss != null and ss.has_method("damage_scale"):
		amount *= float(ss.damage_scale(self))
		if amount <= 0.0:
			return 0.0
	var before := health + armor
	if health_component != null and is_instance_valid(health_component) and health_component.has_method("take_damage"):
		health_component.take_damage(amount, attacker, hit_pos, headshot)
		_sync_health()
	else:
		var remaining := amount
		if armor > 0.0:
			var absorbed := minf(armor, remaining * Tuning.PLAYER_ARMOR_ABSORB)
			armor -= absorbed
			remaining -= absorbed
		health = maxf(health - remaining, 0.0)
	var applied := maxf(before - (health + armor), 0.0)
	_since_hit = 0.0
	var from_position := Vector3.ZERO
	if attacker is Node3D and is_instance_valid(attacker):
		from_position = (attacker as Node3D).global_position
	damage_taken.emit(applied, from_position)
	if health <= 0.0:
		_die(attacker)
	return applied


func _regen(delta: float) -> void:
	_since_hit += delta
	if _since_hit < Tuning.PLAYER_REGEN_DELAY or health >= max_health:
		return
	var amount := Tuning.PLAYER_REGEN_RATE * delta
	if health_component != null and is_instance_valid(health_component) and health_component.has_method("heal"):
		health_component.heal(amount)
		_sync_health()
	else:
		health = minf(health + amount, max_health)


func _die(by: Node) -> void:
	if dead:
		return
	dead = true
	health = 0.0
	killer = by
	_dead_time = 0.0
	_death_pitch = head.rotation.x
	_death_roll = camera.rotation.z if camera != null else 0.0
	_death_eye = eye_height
	wish_dir = Vector3.ZERO
	wish_input = Vector2.ZERO
	jump_buffer = 0.0
	camera_roll = 0.0
	set_meta("dead", true)
	died.emit(self, by)


## Dead: no input, gravity plus friction to a stop, camera tips to the floor, then respawn.
func _dead_process(delta: float) -> void:
	_dead_time += delta
	if not is_on_floor():
		velocity.y -= Tuning.GRAVITY * delta
	else:
		var speed := horizontal_speed()
		if speed > 0.0001:
			var keep: float = maxf(speed - speed * Tuning.PLAYER_DEATH_FRICTION * delta - Tuning.PLAYER_DEATH_FRICTION * delta, 0.0) / speed
			velocity.x *= keep
			velocity.z *= keep
	move_and_slide()

	var t := smoothstep(0.0, 1.0, clampf(_dead_time / Tuning.PLAYER_DEATH_TILT_TIME, 0.0, 1.0))
	head.rotation.x = lerpf(_death_pitch, deg_to_rad(Tuning.PLAYER_DEATH_TILT_PITCH), t)
	if camera != null:
		camera.rotation.z = lerpf(_death_roll, deg_to_rad(Tuning.PLAYER_DEATH_TILT_ROLL), t)
	eye_height = lerpf(_death_eye, Tuning.PLAYER_DEATH_EYE, t)
	head.position.y = eye_height
	if _third_person_debug:
		head.position.y += Tuning.BODY_DEBUG_CAM_UP

	if _dead_time >= Tuning.RESPAWN_DELAY:
		respawn()


func respawn() -> void:
	var team := ""
	if has_meta("team"):
		team = str(get_meta("team"))
	var placed := false
	var ss := _spawn_system()
	if ss != null:
		if ss.has_method("spawn"):
			placed = ss.spawn(self, team) != null
		elif ss.has_method("respawn_point"):
			placed = _place_at(ss.respawn_point(team))
		elif ss.has_method("pick_spawn"):
			placed = _place_at(ss.pick_spawn(team, self))
	if not placed and is_inside_tree():
		var spawns := get_tree().get_nodes_in_group("player_spawn")
		if spawns.size() > 0:
			_place_at(spawns[0])
	velocity = Vector3.ZERO

	if health_component != null and is_instance_valid(health_component) and health_component.has_method("reset"):
		health_component.reset()
		_sync_health()
	else:
		health = max_health
		armor = Tuning.PLAYER_MAX_ARMOR
	dead = false
	killer = null
	_since_hit = 1000.0
	_dead_time = 0.0
	set_meta("dead", false)

	set_crouched(false)
	head.rotation.x = 0.0
	camera_roll = 0.0
	if camera != null:
		camera.rotation.z = 0.0
	eye_height = target_eye
	head.position.y = eye_height
	_was_on_floor = true
	_fall_speed = 0.0
	_impact_speed = 0.0
	air_time = 0.0
	_last_yaw = rotation.y
	respawned.emit(self)


func _place_at(point: Variant) -> bool:
	if not (point is Node3D) or not is_instance_valid(point):
		return false
	var p := point as Node3D
	global_transform = Transform3D(Basis(Vector3.UP, p.global_rotation.y), p.global_position)
	return true


func _accelerate(wish_speed: float, accel: float, delta: float) -> void:
	if wish_dir == Vector3.ZERO:
		return
	var horiz := Vector3(velocity.x, 0.0, velocity.z)
	var add_speed := wish_speed - horiz.dot(wish_dir)
	if add_speed <= 0.0:
		return
	var accel_speed: float = min(accel * delta * wish_speed, add_speed)
	velocity += wish_dir * accel_speed


func _normal_move(delta: float) -> void:
	var on_floor := is_on_floor()

	if not on_floor:
		velocity.y -= Tuning.GRAVITY * delta

	var walking := Input.is_action_pressed("walk") or crouched
	var wish_speed: float = Tuning.WALK_SPEED if walking else Tuning.SPRINT_SPEED

	if on_floor:
		var speed := horizontal_speed()
		if speed > 0.0001:
			var drop := speed * Tuning.GROUND_FRICTION * delta
			var keep: float = max(speed - drop, 0.0) / speed
			velocity.x *= keep
			velocity.z *= keep
		_accelerate(wish_speed, Tuning.GROUND_ACCEL, delta)
	else:
		_accelerate(min(wish_speed, 1.5), Tuning.AIR_ACCEL, delta)

	if (on_floor or coyote > 0.0) and consume_jump():
		velocity.y = Tuning.JUMP_SPEED

	if on_floor:
		set_crouched(Input.is_action_pressed("crouch"))

	move_and_slide()


func _ability_with(prop: String) -> Object:
	for a in abilities:
		if a != null and is_instance_valid(a) and prop in a:
			return a
	return null


func _ability_bool(prop: String) -> bool:
	var a := _ability_with(prop)
	if a == null:
		return false
	return bool(a.get(prop))


## Player anim contract: the animation system and bots read exactly these keys.
func get_anim_state() -> Dictionary:
	var on_floor_now := is_on_floor()
	var yaw_basis := Basis(Vector3.UP, rotation.y)
	var vel_local: Vector3 = yaw_basis.inverse() * velocity

	var wallrun_side := 0
	var wr := _ability_with("running")
	if wr != null and bool(wr.get("running")) and "side" in wr:
		wallrun_side = int(signf(float(wr.get("side"))))

	var mantling := false
	var mantle_t := 0.0
	var mt := _ability_with("active")
	if mt != null and bool(mt.get("active")):
		mantling = true
		if "mantle_t" in mt:
			mantle_t = clampf(float(mt.get("mantle_t")), 0.0, 1.0)
		elif "t" in mt and Tuning.MANTLE_DURATION > 0.0:
			mantle_t = clampf(float(mt.get("t")) / Tuning.MANTLE_DURATION, 0.0, 1.0)

	var sliding := _ability_bool("sliding")
	var speed := horizontal_speed()
	var walking := Input.is_action_pressed("walk")
	var sprinting: bool = on_floor_now and not crouched and not sliding and not walking \
		and speed >= Tuning.ANIM_SPRINT_MIN_SPEED

	var aiming := false
	var aim_amount := 0.0
	var firing := false
	var reloading := false
	var inspecting := false
	var tree := get_tree()
	var gun: Object = null
	if tree != null:
		gun = tree.get_first_node_in_group("gun")
	if gun != null and is_instance_valid(gun):
		if "aim_amount" in gun:
			aim_amount = clampf(float(gun.get("aim_amount")), 0.0, 1.0)
		elif "ads" in gun:
			aim_amount = clampf(float(gun.get("ads")), 0.0, 1.0)
		if "aiming" in gun:
			aiming = bool(gun.get("aiming"))
		else:
			aiming = aim_amount >= Tuning.ANIM_AIM_THRESHOLD
		if "firing" in gun:
			firing = bool(gun.get("firing"))
		elif "since_shot" in gun:
			firing = float(gun.get("since_shot")) < Tuning.ANIM_FIRING_WINDOW
		if "reloading" in gun:
			reloading = bool(gun.get("reloading"))
		if "inspecting" in gun:
			inspecting = bool(gun.get("inspecting"))

	var health_ratio := clampf(health / max_health, 0.0, 1.0) if max_health > 0.0 else 0.0

	var team := ""
	if has_meta("team"):
		team = str(get_meta("team"))

	return {
		"speed": speed,
		"vel_local": vel_local,
		"wish_local": wish_input,
		"on_floor": on_floor_now,
		"crouched": crouched,
		"sprinting": sprinting,
		"sliding": sliding,
		"wallrun_side": wallrun_side,
		"mantling": mantling,
		"mantle_t": mantle_t,
		"vaulting": _ability_bool("vaulting"),
		"air_time": air_time,
		"look_pitch": head.rotation.x if head != null else 0.0,
		"turn_rate": turn_rate,
		"aiming": aiming,
		"aim_amount": aim_amount,
		"firing": firing,
		"reloading": reloading,
		"inspecting": inspecting,
		"health_ratio": health_ratio,
		"dead": dead,
		"team": team,
	}
