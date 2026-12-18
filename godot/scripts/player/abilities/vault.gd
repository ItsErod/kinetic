extends Node
## Vault ability: sprinting into a waist high obstacle with jump pressed or held carries
## the player over it along a low arc, keeping most of the entry speed.
## Called by player.gd as physics(p, delta) -> bool. Returns true only while vaulting.
## Runs before mantle.gd, so anything too tall or too deep falls through to the mantle.
## Note: no property named "active" here, player.gd uses that name to find the mantle.

const Tuning = preload("res://scripts/tuning.gd")

var vaulting := false
var vault_t := 0.0 # 0 to 1 progress, for animation

var _time := 0.0
var _duration := Tuning.VAULT_TIME
var _start := Vector3.ZERO
var _land := Vector3.ZERO
var _lift := 0.0
var _forward := Vector3.ZERO
var _exit_speed := 0.0
var _dipped := false
var _cam: Camera3D = null
var _cam_applied := 0.0


func physics(p: CharacterBody3D, delta: float) -> bool:
	if p == null:
		return false
	if vaulting:
		return _update(p, delta)
	if _try_start(p):
		return _update(p, delta)
	return false


func _exit_tree() -> void:
	_set_cam_tilt(0.0)


func _try_start(p: CharacterBody3D) -> bool:
	if p.get("crouched") == true:
		return false
	var jump_down: bool = Input.is_action_pressed("jump") or float(p.get("jump_buffer")) > 0.0
	if not jump_down:
		return false

	var fwd: Vector3 = -p.global_basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		return false
	fwd = fwd.normalized()

	var wish: Vector3 = p.wish_dir
	if wish.dot(fwd) <= Tuning.VAULT_FORWARD_DOT:
		return false
	var hvel := Vector3(p.velocity.x, 0.0, p.velocity.z)
	var entry_speed: float = hvel.length()
	if hvel.dot(fwd) < Tuning.VAULT_MIN_SPEED:
		return false
	if hvel.normalized().dot(fwd) <= Tuning.VAULT_FORWARD_DOT:
		return false

	var world := p.get_world_3d()
	if world == null:
		return false
	var space := world.direct_space_state
	if space == null:
		return false
	var exclude: Array[RID] = [p.get_rid()]
	var mask: int = p.collision_mask
	var feet: Vector3 = p.global_position

	# Knee ray: an obstacle face must be right in front of us.
	var knee_from: Vector3 = feet + Vector3.UP * Tuning.VAULT_KNEE_HEIGHT
	var knee_hit := _ray(space, knee_from, knee_from + fwd * Tuning.VAULT_REACH, exclude, mask)
	if knee_hit.is_empty():
		return false
	if knee_hit.get("collider") is CharacterBody3D:
		return false # never vault other runners
	var face_n: Vector3 = knee_hit["normal"]
	if absf(face_n.y) > 0.5:
		return false
	var near_dist: float = (knee_hit["position"] as Vector3 - knee_from).dot(fwd)

	# Down ray from above: find the obstacle top just past the near face.
	# Walls in group "wallrun" are treated like any other obstacle here, so low ones vault.
	var top_y := 0.0
	var probe_top: float = feet.y + Tuning.VAULT_MAX_HEIGHT + 0.25
	var probe_floor: float = feet.y + Tuning.VAULT_MIN_HEIGHT * 0.5
	var base: Vector3 = feet + fwd * (near_dist + 0.08)
	var top_hit := _ray(space, Vector3(base.x, probe_top, base.z), Vector3(base.x, probe_floor, base.z), exclude, mask)
	if top_hit.is_empty():
		return false # too tall (ray starts inside it) or nothing there
	var top_pos: Vector3 = top_hit["position"]
	if (top_hit["normal"] as Vector3).y <= 0.7:
		return false
	var h: float = top_pos.y - feet.y
	if h < Tuning.VAULT_MIN_HEIGHT or h > Tuning.VAULT_MAX_HEIGHT:
		return false
	top_y = top_pos.y

	# Something above the obstacle top within head room of the reach? Then it is a window
	# or a taller wall behind, so leave it alone.
	var high_from: Vector3 = feet + Vector3.UP * (Tuning.VAULT_MAX_HEIGHT + 0.2)
	var high_hit := _ray(space, high_from, high_from + fwd * (near_dist + 0.3), exclude, mask)
	if not high_hit.is_empty():
		return false

	# Depth scan: walk forward over the top until it drops away.
	var far_dist := -1.0
	var d: float = near_dist + 0.08 + Tuning.VAULT_DEPTH_STEP
	var limit: float = near_dist + Tuning.VAULT_MAX_DEPTH
	while d <= limit + 0.001:
		var b: Vector3 = feet + fwd * d
		var hit := _ray(space, Vector3(b.x, top_y + 0.3, b.z), Vector3(b.x, top_y - 0.2, b.z), exclude, mask)
		if hit.is_empty():
			far_dist = d
			break
		if (hit["position"] as Vector3).y > top_y + 0.25:
			return false # obstacle steps up, not a clean vault
		d += Tuning.VAULT_DEPTH_STEP
	if far_dist < 0.0:
		return false # too deep, that is a ledge for the mantle

	# Landing spot past the far edge, on whatever floor is there.
	var radius: float = Tuning.RADIUS
	var land_dist: float = far_dist + radius + Tuning.VAULT_LAND_MARGIN
	var lb: Vector3 = feet + fwd * land_dist
	var land := Vector3(lb.x, feet.y, lb.z)
	var floor_hit := _ray(space, Vector3(lb.x, top_y - 0.05, lb.z), Vector3(lb.x, feet.y - 2.0, lb.z), exclude, mask)
	if not floor_hit.is_empty():
		var fy: float = (floor_hit["position"] as Vector3).y
		if fy > feet.y + Tuning.VAULT_MAX_STEP_UP:
			return false
		land.y = max(fy, feet.y - 0.5) + 0.02
		if fy < feet.y:
			land.y = feet.y # drop happens under gravity after the vault

	# Clear space: body over the top and at the landing spot, and nothing over our head on the way up.
	var apex_y: float = top_y + Tuning.VAULT_CLEARANCE
	var over := feet + fwd * ((near_dist + far_dist) * 0.5)
	over.y = apex_y
	var shape := CapsuleShape3D.new()
	shape.radius = radius * 0.9
	shape.height = Tuning.STAND_HEIGHT
	if _blocked(space, shape, over, exclude, mask):
		return false
	if _blocked(space, shape, land + Vector3.UP * 0.05, exclude, mask):
		return false
	var head_from: Vector3 = feet + Vector3.UP * (Tuning.STAND_HEIGHT - 0.1)
	var head_hit := _ray(space, head_from, head_from + Vector3.UP * (apex_y - feet.y + 0.15), exclude, mask)
	if not head_hit.is_empty():
		return false

	# Arc: linear base from start to land plus a flat topped lift solved to clear the top.
	var total: float = Vector2(land.x - feet.x, land.z - feet.z).length()
	if total < 0.1:
		return false
	var s_near: float = clampf((near_dist - radius) / total, 0.12, 0.88)
	var s_far: float = clampf((far_dist + radius) / total, s_near, 0.88)
	var lift := 0.0
	for s in [s_near, s_far]:
		var need: float = apex_y - lerpf(feet.y, land.y, s)
		lift = max(lift, need / _arc_shape(s))
	if lift > Tuning.VAULT_MAX_LIFT:
		return false

	vaulting = true
	_time = 0.0
	vault_t = 0.0
	_start = feet
	_land = land
	_lift = lift
	_forward = fwd
	_exit_speed = entry_speed * Tuning.VAULT_SPEED_KEEP
	_duration = clampf(total / max(entry_speed, 0.1), Tuning.VAULT_TIME, Tuning.VAULT_TIME_MAX)
	_dipped = false
	_cam = p.get("camera") as Camera3D
	p.set("jump_buffer", 0.0)
	p.set("coyote", 0.0)
	_emit(p, "vault_started")
	return true


func _update(p: CharacterBody3D, delta: float) -> bool:
	_time += delta
	var u: float = clampf(_time / _duration, 0.0, 1.0)
	vault_t = u
	var prev: Vector3 = p.global_position
	var pos: Vector3 = _start.lerp(_land, u)
	pos.y = lerpf(_start.y, _land.y, u) + _lift * _arc_shape(u)
	p.global_position = pos
	if delta > 0.0:
		p.velocity = (pos - prev) / delta
	p.camera_roll = 0.0

	# Small camera dip and forward tilt at the top.
	if not _dipped and u >= 0.5:
		_dipped = true
		if p.has_method("apply_land_dip"):
			p.apply_land_dip(Tuning.VAULT_DIP_FALL_SPEED)
	_set_cam_tilt(-deg_to_rad(Tuning.VAULT_CAM_TILT) * sin(u * PI))

	if u >= 1.0:
		vaulting = false
		vault_t = 0.0
		_set_cam_tilt(0.0)
		p.velocity = _forward * _exit_speed
	return true


## Flat topped arc profile, 0 at both ends, 1 at the middle.
static func _arc_shape(s: float) -> float:
	var x: float = 2.0 * s - 1.0
	return maxf(1.0 - x * x * x * x, 0.001)


## Camera tilt is applied as a delta so the tablet rig and others can share camera.rotation.x.
func _set_cam_tilt(angle: float) -> void:
	if _cam == null or not is_instance_valid(_cam):
		_cam_applied = 0.0
		return
	_cam.rotation.x += angle - _cam_applied
	_cam_applied = angle


static func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3, exclude: Array[RID], mask: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
	return space.intersect_ray(q)


static func _blocked(space: PhysicsDirectSpaceState3D, shape: CapsuleShape3D, feet: Vector3, exclude: Array[RID], mask: int) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.transform = Transform3D(Basis.IDENTITY, feet + Vector3.UP * (shape.height * 0.5))
	q.collision_mask = mask
	q.exclude = exclude
	return not space.intersect_shape(q, 1).is_empty()


func _emit(p, sig: String, args: Array = []) -> void:
	if p != null and p.has_signal(sig):
		p.callv("emit_signal", [sig, p] + args)
