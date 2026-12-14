extends Node
## Titanfall style wall run. Hold jump near a "wallrun" wall while airborne and fast enough:
## hold altitude briefly, then dip off. Press jump again to kick off the wall.

const Tuning = preload("res://scripts/tuning.gd")

var running := false
var t := 0.0
var normal := Vector3.ZERO
var side := 0.0
var lockout_wall = null
var lockout_t := 0.0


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
	running = false
	t = 0.0
	p.camera_roll = 0.0


func physics(p: CharacterBody3D, delta: float) -> bool:
	lockout_t = max(lockout_t - delta, 0.0)
	if lockout_t <= 0.0:
		lockout_wall = null

	var hit := _wall_check(p)

	if not running:
		if p.is_on_floor() or not Input.is_action_pressed("jump"):
			return false
		if p.horizontal_speed() < Tuning.WALL_RUN_MIN_SPEED or hit.is_empty():
			return false
		running = true
		t = 0.0
		# Clear the buffered press that started the run so it does not count as a kick.
		p.consume_jump()
	else:
		# Wall kick
		if Input.is_action_just_pressed("jump") or p.consume_jump():
			var horiz := Vector3(p.velocity.x, 0.0, p.velocity.z)
			var tangent := horiz.normalized() if horiz.length_squared() > 0.0001 else Vector3.ZERO
			if tangent == Vector3.ZERO:
				var fwd: Vector3 = -p.global_basis.z
				tangent = (fwd - normal * fwd.dot(normal))
				tangent.y = 0.0
				tangent = tangent.normalized()
			p.velocity = tangent * Tuning.WALL_KICK_FORWARD + normal * Tuning.WALL_KICK_OUT + Vector3.UP * Tuning.WALL_KICK_UP
			if not hit.is_empty():
				lockout_wall = hit["collider"]
			lockout_t = Tuning.WALL_RELATCH
			_end(p)
			p.move_and_slide()
			return true

		if hit.is_empty() or p.is_on_floor() or t > Tuning.WALL_RUN_MAX or not Input.is_action_pressed("jump"):
			_end(p)
			return false

	normal = hit["normal"]
	normal.y = 0.0
	if normal.length_squared() > 0.0001:
		normal = normal.normalized()
	side = hit["side"]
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
	return true
