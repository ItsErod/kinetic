extends Node
## Mirror's Edge style wall run. Hold jump while airborne and fast enough near a "wallrun" wall,
## at up to WALLRUN_MAX_ENTRY_ANGLE_DEG between velocity and the wall plane. Latching keeps the
## incoming horizontal speed, turns it along the wall and adds a small boost. Vertical speed eases
## to a gentle hold, then dips off after WALL_RUN_HOLD until WALL_RUN_MAX.
## Press jump again to kick out and forward (biased toward the look direction). Crouch or steer
## away from the wall to let go cleanly. WALL_RELATCH blocks only the wall you kicked from, so
## wall to wall chains along a corridor work straight away.

const Tuning = preload("res://scripts/tuning.gd")

var running := false
var t := 0.0
var normal := Vector3.ZERO
var side := 0.0
var lockout_wall = null
var lockout_normal := Vector3.ZERO
var lockout_t := 0.0
var spent_wall = null
var spent_normal := Vector3.ZERO
var wall = null
var kick_available := false
var grace_t := 0.0
var meters := 0.0
var run_speed := 0.0
var run_dir := Vector3.ZERO
var roll_amount := 0.0
var _roll_owned := false
var _last_pos := Vector3.ZERO


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func _flat_dir(v: Vector3) -> Vector3:
	var f := Vector3(v.x, 0.0, v.z)
	return f.normalized() if f.length_squared() > 0.000001 else Vector3.ZERO


func _same_wall(collider, n: Vector3, other, other_n: Vector3) -> bool:
	if other == null or collider != other:
		return false
	return n.dot(other_n) > Tuning.WALLRUN_SAME_WALL_NORMAL_DOT


func _blocked(collider, n: Vector3) -> bool:
	if lockout_t > 0.0 and _same_wall(collider, n, lockout_wall, lockout_normal):
		return true
	return _same_wall(collider, n, spent_wall, spent_normal)


## Casts flat rays around the player and returns the closest usable wall as a Dictionary with
## "normal", "collider" and "dist", or an empty Dictionary. While running only the current wall
## direction is probed first, so curved walls keep the run going.
func _wall_check(p: CharacterBody3D, latching: bool) -> Dictionary:
	var world := p.get_world_3d()
	if world == null:
		return {}
	var space := world.direct_space_state
	if space == null:
		return {}
	var from: Vector3 = p.global_position + Vector3.UP * Tuning.WALLRUN_RAY_HEIGHT
	var length: float = Tuning.WALL_RUN_DETECT + Tuning.RADIUS
	var right: Vector3 = _flat_dir(p.global_basis.x)
	var vdir := _flat_dir(p.velocity)
	var dirs: Array = []
	if running and normal != Vector3.ZERO:
		dirs.append(-normal)
	if vdir != Vector3.ZERO:
		var vright := vdir.cross(Vector3.UP)
		dirs.append(vright)
		dirs.append(-vright)
		dirs.append((vdir + vright).normalized())
		dirs.append((vdir - vright).normalized())
		dirs.append(vdir)
	if right != Vector3.ZERO:
		dirs.append(right)
		dirs.append(-right)
	var max_dot: float = sin(deg_to_rad(Tuning.WALLRUN_MAX_ENTRY_ANGLE_DEG))
	var best := {}
	var best_dist := INF
	for d in dirs:
		var query := PhysicsRayQueryParameters3D.create(from, from + (d as Vector3) * length)
		query.exclude = [p.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var collider = hit.get("collider")
		if collider == null or not (collider is Node) or not (collider as Node).is_in_group("wallrun"):
			continue
		var n := _flat_dir(hit.get("normal", Vector3.ZERO))
		if n == Vector3.ZERO:
			continue
		# Perpendicular distance from the body axis to the wall plane.
		var dist: float = (from - (hit["position"] as Vector3)).dot(n)
		if dist < 0.0 or dist > length:
			continue
		if latching:
			if _blocked(collider, n):
				continue
			# Angle between velocity and the wall plane must be small enough.
			if vdir == Vector3.ZERO or absf(vdir.dot(n)) > max_dot:
				continue
		elif running and wall != null and collider != wall and _blocked(collider, n):
			continue
		if dist < best_dist:
			best_dist = dist
			best = {"normal": n, "collider": collider, "dist": dist}
	return best


## +1 when the wall is on the right of the run direction, -1 when on the left.
func _side_for(dir: Vector3, n: Vector3) -> float:
	var r := dir.cross(Vector3.UP)
	return 1.0 if r.dot(-n) >= 0.0 else -1.0


func _latch(p: CharacterBody3D, hit: Dictionary) -> void:
	running = true
	t = 0.0
	kick_available = true
	grace_t = 0.0
	wall = hit.get("collider")
	normal = hit["normal"]
	spent_wall = null
	# Keep the incoming horizontal speed, turned along the wall, plus a small boost.
	var h := _flat(p.velocity)
	var incoming := h.length()
	var along := h - normal * h.dot(normal)
	along.y = 0.0
	if along.length_squared() < 0.0001:
		var fwd := _flat_dir(-p.global_basis.z)
		along = fwd - normal * fwd.dot(normal)
		along.y = 0.0
	run_dir = along.normalized() if along.length_squared() > 0.0001 else Vector3.ZERO
	run_speed = incoming + Tuning.WALLRUN_ENTRY_BOOST
	# Clear the buffered press that started the run so it does not count as a kick.
	p.consume_jump(false)
	meters = 0.0
	_last_pos = p.global_position
	side = _side_for(run_dir, normal)
	_emit(p, "wall_run_started", [int(signf(side))])


## Lets go of the wall without a kick: keep the run speed, drift off the wall a little.
func _end(p: CharacterBody3D) -> void:
	if not running:
		return
	if kick_available:
		grace_t = Tuning.WALL_JUMP_GRACE
	spent_wall = wall
	spent_normal = normal
	if not p.is_on_floor():
		var h := run_dir * run_speed + normal * Tuning.WALLRUN_DROP_PUSH
		p.velocity.x = h.x
		p.velocity.z = h.z
	_announce_end(p)
	running = false
	t = 0.0


func _kick(p: CharacterBody3D) -> void:
	var n := normal
	var tangent := run_dir
	if tangent == Vector3.ZERO:
		var h := _flat(p.velocity)
		tangent = h - n * h.dot(n)
		tangent.y = 0.0
		tangent = tangent.normalized() if tangent.length_squared() > 0.0001 else Vector3.ZERO
	var forward_speed: float = max(Tuning.WALL_KICK_FORWARD, run_speed)
	var kick_h := tangent * forward_speed + n * Tuning.WALL_KICK_OUT
	var kick_len := kick_h.length()
	var kick_dir := kick_h / kick_len if kick_len > 0.0001 else n
	# Bias toward where the player looks (up to WALL_KICK_LOOK_BLEND), never back into the wall.
	var look := -p.global_basis.z
	if p.get("camera") is Node3D:
		look = -(p.get("camera") as Node3D).global_basis.z
	var look_h := _flat_dir(look)
	if look_h != Vector3.ZERO:
		var blended := kick_dir.lerp(look_h, Tuning.WALL_KICK_LOOK_BLEND)
		blended.y = 0.0
		if blended.length_squared() > 0.0001:
			blended = blended.normalized()
			var out := blended.dot(n)
			if out < Tuning.WALL_KICK_MIN_OUT_DOT:
				blended += n * (Tuning.WALL_KICK_MIN_OUT_DOT - out)
				blended = blended.normalized()
			kick_dir = blended
	var v := kick_dir * kick_len
	p.velocity = Vector3(v.x, Tuning.WALL_KICK_UP, v.z)
	kick_available = false
	grace_t = 0.0
	_emit(p, "jumped")
	if wall != null:
		lockout_wall = wall
		lockout_normal = n
		lockout_t = Tuning.WALL_RELATCH
	spent_wall = null
	_announce_end(p)
	running = false
	t = 0.0
	p.move_and_slide()


func physics(p: CharacterBody3D, delta: float) -> bool:
	lockout_t = max(lockout_t - delta, 0.0)
	if lockout_t <= 0.0:
		lockout_wall = null

	grace_t = max(grace_t - delta, 0.0)
	if p.is_on_floor():
		grace_t = 0.0
		kick_available = false
		spent_wall = null

	if not running:
		# Late wall jump: just left the wall and still have this touch's kick.
		if grace_t > 0.0 and kick_available and not p.is_on_floor() and p.consume_jump(false):
			_kick(p)
			return true
		if p.is_on_floor() or not Input.is_action_pressed("jump"):
			return false
		if p.horizontal_speed() < Tuning.WALL_RUN_MIN_SPEED:
			return false
		var latch_hit := _wall_check(p, true)
		if latch_hit.is_empty():
			return false
		_latch(p, latch_hit)
	else:
		# Wall kick: press jump again while running.
		if p.consume_jump(false) and kick_available:
			_kick(p)
			return true
		var letgo: bool = Input.is_action_pressed("crouch")
		var wish: Vector3 = p.get("wish_dir") if p.get("wish_dir") is Vector3 else Vector3.ZERO
		if wish.dot(normal) > Tuning.WALLRUN_LETGO_DOT:
			letgo = true
		var hit := _wall_check(p, false)
		if letgo or hit.is_empty() or p.is_on_floor() or t > Tuning.WALL_RUN_MAX:
			_end(p)
			return false
		var new_n: Vector3 = hit["normal"]
		wall = hit.get("collider")
		# Follow curved walls: re-project the run direction onto the new wall plane.
		var along := run_dir - new_n * run_dir.dot(new_n)
		along.y = 0.0
		if along.length_squared() > 0.0001:
			run_dir = along.normalized()
		normal = new_n
		side = _side_for(run_dir, normal)

	t += delta

	# Forward: maintained with a small decay, plus a push into the wall to stay attached.
	run_speed = max(run_speed - Tuning.WALLRUN_SPEED_DECAY * delta, min(run_speed, Tuning.WALLRUN_MIN_RUN_SPEED))
	var h := run_dir * run_speed - normal * Tuning.WALLRUN_STICK
	p.velocity.x = h.x
	p.velocity.z = h.z

	# Vertical: ease to a gentle hold, then dip off.
	if t < Tuning.WALL_RUN_HOLD:
		var w: float = 1.0 - exp(-Tuning.WALLRUN_VERTICAL_EASE * delta)
		p.velocity.y = lerp(p.velocity.y, Tuning.WALLRUN_HOLD_VY, w)
	else:
		p.velocity.y -= Tuning.GRAVITY * Tuning.WALLRUN_DIP_GRAVITY_SCALE * delta

	p.move_and_slide()
	# Distance travelled along the wall (horizontal), reported on wall_run_ended.
	var step: Vector3 = p.global_position - _last_pos
	step.y = 0.0
	meters += step.length()
	_last_pos = p.global_position
	return true


## Camera roll toward the wall and fov widening, eased in and out. Runs after the player's own
## physics step (child node), so it has the final say on the camera roll while it is active.
func _physics_process(delta: float) -> void:
	var p := get_parent() as CharacterBody3D
	if p == null:
		return
	if running:
		roll_amount = min(roll_amount + delta / max(Tuning.WALLRUN_ROLL_IN_TIME, 0.001), 1.0)
	else:
		roll_amount = max(roll_amount - delta / max(Tuning.WALLRUN_ROLL_OUT_TIME, 0.001), 0.0)
	var eased: float = smoothstep(0.0, 1.0, roll_amount)
	if "fov_offset" in p:
		p.set("fov_offset", Tuning.WALLRUN_FOV_KICK * eased)
	var cam = p.get("camera")
	if not (cam is Node3D):
		return
	if eased <= 0.0:
		_roll_owned = false
		return
	_roll_owned = true
	# Roll toward the wall relative to where the camera faces (positive z roll tilts left).
	var right := _flat_dir((cam as Node3D).global_basis.x)
	var wall_on_right: float = clampf(right.dot(-normal), -1.0, 1.0)
	var wall_roll: float = -deg_to_rad(Tuning.WALL_RUN_CAMERA_ROLL_DEG) * wall_on_right
	var base_roll: float = float(p.get("camera_roll")) if p.get("camera_roll") != null else 0.0
	(cam as Node3D).rotation.z = lerp(base_roll, wall_roll, eased)


func _announce_end(p: CharacterBody3D) -> void:
	if running:
		_emit(p, "wall_run_ended", [meters])


func _emit(p, sig: String, args: Array = []) -> void:
	if p != null and p.has_signal(sig):
		p.callv("emit_signal", [sig, p] + args)
