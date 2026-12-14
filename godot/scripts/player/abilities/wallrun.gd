extends Node
## Titanfall style wall run. Hold jump near a "wallrun" wall while airborne and fast enough:
## hold altitude briefly, then dip off. Press jump again to kick off the wall (out and forward).
## One wall jump per wall touch; a short grace window after leaving the wall still allows it.
## Crouch drops off the wall.

const Tuning = preload("res://scripts/tuning.gd")

var running := false
var t := 0.0
var normal := Vector3.ZERO
var side := 0.0
var lockout_wall = null
var lockout_t := 0.0
var wall = null
var kick_available := false
var grace_t := 0.0
var meters := 0.0
var _last_pos := Vector3.ZERO


## Returns a Dictionary with "normal", "side" and "collider", or an empty Dictionary.
func _wall_check(p: CharacterBody3D) -> Dictionary:
	var world := p.get_world_3d()
	if world == null:
		return {}
	var space := world.direct_space_state
	if space == null:
		return {}
	var from: Vector3 = p.global_position + Vector3.UP * 1.0
	var length: float = Tuning.WALL_RUN_DETECT + Tuning.RADIUS
	var right: Vector3 = p.global_basis.x.normalized()
	for s in [1.0, -1.0]:
		var to: Vector3 = from + right * s * length
		var query := PhysicsRayQueryParameters3D.create(from, to)
		query.exclude = [p.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			continue
		var collider = hit.get("collider")
		if collider == null or not (collider is Node):
			continue
		if not (collider as Node).is_in_group("wallrun"):
			continue
		if lockout_t > 0.0 and collider == lockout_wall:
			continue
		return {"normal": hit.get("normal", Vector3.ZERO), "side": s, "collider": collider}
	return {}


func _end(p: CharacterBody3D) -> void:
	if running and kick_available:
		grace_t = Tuning.WALL_JUMP_GRACE
	_announce_end(p)
	running = false
	t = 0.0
	p.camera_roll = 0.0


func _kick(p: CharacterBody3D) -> void:
	# Forward: the along-wall part of our motion, or the look direction projected on the wall.
	var horiz := Vector3(p.velocity.x, 0.0, p.velocity.z)
	var tangent := horiz - normal * horiz.dot(normal)
	tangent.y = 0.0
	if tangent.length_squared() < 0.01:
		var fwd: Vector3 = -p.global_basis.z
		tangent = fwd - normal * fwd.dot(normal)
		tangent.y = 0.0
	tangent = tangent.normalized() if tangent.length_squared() > 0.0001 else Vector3.ZERO
	p.velocity = tangent * Tuning.WALL_KICK_FORWARD + normal * Tuning.WALL_KICK_OUT + Vector3.UP * Tuning.WALL_KICK_UP
	kick_available = false
	grace_t = 0.0
	_emit(p, "jumped")
	if wall != null:
		lockout_wall = wall
	lockout_t = Tuning.WALL_RELATCH
	_announce_end(p)
	running = false
	t = 0.0
	p.camera_roll = 0.0
	p.move_and_slide()


func physics(p: CharacterBody3D, delta: float) -> bool:
	lockout_t = max(lockout_t - delta, 0.0)
	if lockout_t <= 0.0:
		lockout_wall = null

	grace_t = max(grace_t - delta, 0.0)
	if p.is_on_floor():
		grace_t = 0.0
		kick_available = false

	var hit := _wall_check(p)

	if not running:
		# Late wall jump: just left the wall and still have this touch's kick.
		if grace_t > 0.0 and kick_available and not p.is_on_floor() and p.consume_jump(false):
			_kick(p)
			return true
		if p.is_on_floor() or not Input.is_action_pressed("jump"):
			return false
		if p.horizontal_speed() < Tuning.WALL_RUN_MIN_SPEED or hit.is_empty():
			return false
		running = true
		t = 0.0
		kick_available = true
		grace_t = 0.0
		wall = hit.get("collider")
		normal = hit["normal"]
		normal.y = 0.0
		if normal.length_squared() > 0.0001:
			normal = normal.normalized()
		# Clear the buffered press that started the run so it does not count as a kick.
		p.consume_jump(false)
		meters = 0.0
		_last_pos = p.global_position
		side = hit["side"]
		_emit(p, "wall_run_started", [int(signf(side))])
	else:
		# Wall kick: press jump again while running.
		if p.consume_jump(false) and kick_available:
			_kick(p)
			return true

		if hit.is_empty() or p.is_on_floor() or t > Tuning.WALL_RUN_MAX or Input.is_action_pressed("crouch"):
			_end(p)
			return false

	normal = hit["normal"]
	normal.y = 0.0
	if normal.length_squared() > 0.0001:
		normal = normal.normalized()
	side = hit["side"]
	wall = hit.get("collider")
	if lockout_t <= 0.0:
		lockout_wall = null

	t += delta

	# Horizontal: project onto the wall plane, keep speed, stick to the wall.
	var h := Vector3(p.velocity.x, 0.0, p.velocity.z)
	var speed := h.length()
	var along := h - normal * h.dot(normal)
	along.y = 0.0
	if along.length_squared() > 0.0001:
		along = along.normalized() * speed
	along += -normal * 1.5
	p.velocity.x = along.x
	p.velocity.z = along.z

	# Vertical: hold altitude, then dip off.
	if t < Tuning.WALL_RUN_HOLD:
		p.velocity.y = 0.0
	else:
		p.velocity.y -= Tuning.GRAVITY * 0.35 * delta

	# Tilt the camera away from the wall.
	p.camera_roll = deg_to_rad(Tuning.WALL_RUN_CAMERA_ROLL_DEG) * side

	p.move_and_slide()
	# Distance travelled along the wall (horizontal), reported on wall_run_ended.
	var step: Vector3 = p.global_position - _last_pos
	step.y = 0.0
	meters += step.length()
	_last_pos = p.global_position
	return true


func _announce_end(p: CharacterBody3D) -> void:
	if running:
		_emit(p, "wall_run_ended", [meters])


func _emit(p, sig: String, args: Array = []) -> void:
	if p != null and p.has_signal(sig):
		p.callv("emit_signal", [sig, p] + args)
