extends Node
## Mantle ability: auto climbs low ledges, tap jump to climb high ledges.
## Climbing while holding forward at speed keeps part of the speed and eases the camera.
## Called by player.gd as physics(p, delta) -> bool. Returns true only while mantling.

const Tuning = preload("res://scripts/tuning.gd")

var active := false
var t := 0.0
var start := Vector3.ZERO
var target := Vector3.ZERO
var exit_speed := 0.0
var forward := Vector3.ZERO
var mantle_t := 0.0 # 0 to 1 progress, read by the anim state
var moving := false # entered holding forward at speed: carry speed out, eased camera
var _cam: Camera3D = null
var _cam_applied := 0.0


func physics(p: CharacterBody3D, delta: float) -> bool:
	if p == null:
		return false
	if active:
		return _update(p, delta)
	if _try_start(p):
		return _update(p, delta)
	return false


func _exit_tree() -> void:
	_set_cam_tilt(0.0)


func _try_start(p: CharacterBody3D) -> bool:
	var fwd: Vector3 = -p.global_basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.0001:
		return false
	fwd = fwd.normalized()

	var wish: Vector3 = p.wish_dir
	if wish.dot(fwd) <= 0.5:
		return false

	var world := p.get_world_3d()
	if world == null:
		return false
	var space := world.direct_space_state
	if space == null:
		return false

	var exclude: Array[RID] = [p.get_rid()]

	# Chest ray: something must be in front of us.
	var chest_from: Vector3 = p.global_position + Vector3.UP * 1.0
	var chest_q := PhysicsRayQueryParameters3D.create(chest_from, chest_from + fwd * 0.8)
	chest_q.exclude = exclude
	var chest_hit := space.intersect_ray(chest_q)
	if chest_hit.is_empty():
		return false

	# Down ray: find the top of the ledge.
	var base: Vector3 = p.global_position + fwd * 0.9
	var down_from: Vector3 = base + Vector3.UP * (Tuning.MANTLE_HIGH + 0.3)
	var down_to: Vector3 = base + Vector3.UP * 0.25
	var down_q := PhysicsRayQueryParameters3D.create(down_from, down_to)
	down_q.exclude = exclude
	var hit := space.intersect_ray(down_q)
	if hit.is_empty():
		return false

	var hit_pos: Vector3 = hit["position"]
	var hit_normal: Vector3 = hit["normal"]
	var h: float = hit_pos.y - p.global_position.y
	if h <= 0.3 or h > Tuning.MANTLE_HIGH:
		return false
	if hit_normal.y <= 0.7:
		return false
	if h > Tuning.MANTLE_LOW and not Input.is_action_pressed("jump"):
		return false

	active = true
	t = 0.0
	forward = fwd
	start = p.global_position
	target = hit_pos + fwd * 0.4 + Vector3.UP * 0.05
	var entry_speed: float = p.horizontal_speed()
	moving = entry_speed >= Tuning.MANTLE_SPEED_MIN
	if moving:
		exit_speed = max(entry_speed * Tuning.MANTLE_EXIT_SPEED_KEEP, Tuning.WALK_SPEED)
	else:
		exit_speed = clamp(entry_speed, Tuning.WALK_SPEED, Tuning.SPRINT_SPEED)
	mantle_t = 0.0
	_cam = p.get("camera") as Camera3D
	p.velocity = Vector3.ZERO
	_emit(p, "mantle_started")
	return true


func _update(p: CharacterBody3D, delta: float) -> bool:
	t += delta
	var u: float = clamp(t / Tuning.MANTLE_DURATION, 0.0, 1.0)
	mantle_t = u
	var e: float = u
	if moving:
		e = smoothstep(0.0, 1.0, u) # ease the climb in and out
		_set_cam_tilt(-deg_to_rad(Tuning.MANTLE_CAM_TILT) * sin(u * PI))
	p.global_position = start.lerp(target, e) + Vector3.UP * sin(e * PI) * 0.3
	p.camera_roll = 0.0
	p.velocity = Vector3.ZERO
	if u >= 1.0:
		active = false
		mantle_t = 0.0
		_set_cam_tilt(0.0)
		var keep_dir: Vector3 = forward
		if moving and p.wish_dir.dot(forward) <= 0.5:
			# Let go of forward during the climb: fall back to the standing exit.
			exit_speed = min(exit_speed, Tuning.WALK_SPEED)
		p.velocity = keep_dir * exit_speed
		moving = false
		_emit(p, "mantled")
	return true


## Camera tilt is applied as a delta so other systems can share camera.rotation.x.
func _set_cam_tilt(angle: float) -> void:
	if _cam == null or not is_instance_valid(_cam):
		_cam_applied = 0.0
		return
	_cam.rotation.x += angle - _cam_applied
	_cam_applied = angle


func _emit(p, sig: String, args: Array = []) -> void:
	if p != null and p.has_signal(sig):
		p.callv("emit_signal", [sig, p] + args)
