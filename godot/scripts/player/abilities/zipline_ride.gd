class_name ZiplineRide
extends Node
## Zipline ride ability. Grab a cable in group "ziplines" from a jump at speed, or press interact at any speed.
## The ride goes toward whichever end the look faces more, gains ZIP_ACCEL downhill and loses it uphill.
## Jump launches with a boost along the look, crouch drops with the ride velocity, the end pops you up.
## Called by player.gd as physics(p, delta) -> bool. Returns true only while riding.

signal zip_started
signal zip_ended(launch_velocity)

const Tuning = preload("res://scripts/tuning.gd")
const SfxRecipes = preload("res://scripts/audio/sfx_recipes.gd")

var active := false
var line: Node3D = null
var t := 0.0
var ride_sign := 1.0          # +1 rides toward end b, -1 toward end a
var speed := 0.0
var ride_velocity := Vector3.ZERO
var anim_pose := "fall"       # pose the anim layer should use while hanging
var _cooldown := 0.0
var _snap := 0.0
var _snap_from := Vector3.ZERO
var _gun: Object = null
var _gun_hip := 0.0
var _gun_ads := 0.0
var _gun_hip_set := 0.0
var _gun_ads_set := 0.0
var _clack: AudioStreamPlayer = null
var _whine: AudioStreamPlayer = null
var _snap_sfx: AudioStreamPlayer = null


func _ready() -> void:
	name = "ZiplineRide"
	if not InputMap.has_action("interact"):
		InputMap.add_action("interact")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		InputMap.action_add_event("interact", ev)
	_pick_pose()
	_build_sfx()


func _exit_tree() -> void:
	_restore_gun()


func physics(p, delta: float) -> bool:
	if p == null:
		return false
	_cooldown = maxf(_cooldown - delta, 0.0)
	if active:
		return _update(p, delta)
	if _try_attach(p):
		return _update(p, delta)
	return false


# Attach -----------------------------------------------------------------------------------------------------

func _try_attach(p) -> bool:
	if _cooldown > 0.0 or not p.is_inside_tree():
		return false
	var interact := InputMap.has_action("interact") and Input.is_action_just_pressed("interact")
	var airborne: bool = not p.is_on_floor()
	if not (airborne or interact):
		return false
	var spd: float = p.velocity.length()
	if spd < Tuning.ZIP_MIN_ATTACH_SPEED and not interact:
		return false
	var hands: Vector3 = p.global_position + Vector3.UP * Tuning.ZIP_HANG_OFFSET
	var best: Node3D = null
	var best_t := 0.0
	var best_d := Tuning.ZIP_ATTACH_RADIUS
	for z in p.get_tree().get_nodes_in_group("ziplines"):
		if not (z is Node3D) or not is_instance_valid(z) or not z.has_method("closest_t"):
			continue
		if z.has_method("is_near") and not z.is_near(p):
			continue
		var zt: float = z.closest_t(hands)
		var d: float = (z.point_at(zt) as Vector3).distance_to(hands)
		if d <= best_d:
			best_d = d
			best = z
			best_t = zt
	if best == null:
		return false
	var m: float = best.ride_margin() if best.has_method("ride_margin") else 0.05
	if best_t < m or best_t > 1.0 - m:
		return false
	_attach(p, best, best_t)
	return true


func _attach(p, z: Node3D, zt: float) -> void:
	line = z
	t = zt
	var look: Vector3 = -p.camera.global_basis.z if p.camera != null else -p.global_basis.z
	var d: Vector3 = z.dir()
	var dotv := look.dot(d)
	if absf(dotv) < 0.001:
		dotv = p.velocity.dot(d)
	ride_sign = 1.0 if dotv >= 0.0 else -1.0
	var tng := _tangent(p)
	speed = clampf(maxf(p.velocity.dot(tng), Tuning.ZIP_BASE_SPEED), Tuning.ZIP_MIN_RIDE_SPEED, Tuning.ZIP_MAX_SPEED)
	ride_velocity = tng * speed
	active = true
	_snap = 0.0
	_snap_from = p.global_position
	p.jump_buffer = 0.0
	if p.crouched:
		p.set_crouched(false)
	_scale_gun(p)
	_shake(0.18)
	_play(_clack, 1.0)
	if _whine != null and _whine.stream != null:
		_whine.play()
	zip_started.emit()


# Ride -------------------------------------------------------------------------------------------------------

func _update(p, delta: float) -> bool:
	if line == null or not is_instance_valid(line) or not line.is_inside_tree():
		_end(p, p.velocity, false)
		return false

	# Dismount: jump launches, crouch drops.
	if p.consume_jump():
		var look: Vector3 = -p.camera.global_basis.z if p.camera != null else -p.global_basis.z
		var launch := ride_velocity + Vector3.UP * Tuning.ZIP_JUMP_UP + look.normalized() * Tuning.ZIP_JUMP_FORWARD_BOOST
		_end(p, launch, true)
		return true
	if Input.is_action_just_pressed("crouch"):
		_end(p, ride_velocity, true)
		return true

	var tng := _tangent(p)
	var grade := tng.y / maxf(Vector2(tng.x, tng.z).length(), 0.05)
	var slope := clampf(-grade / Tuning.ZIP_SLOPE_FULL, -1.0, 1.0)
	speed = clampf(speed + Tuning.ZIP_ACCEL * slope * delta, Tuning.ZIP_MIN_RIDE_SPEED, Tuning.ZIP_MAX_SPEED)
	var span: float = maxf(float(line.get("length")) if "length" in line else 1.0, 0.5)
	t += ride_sign * speed * delta / span
	var m: float = line.ride_margin() if line.has_method("ride_margin") else 0.05
	tng = _tangent(p)
	ride_velocity = tng * speed

	if t <= m or t >= 1.0 - m:
		t = clampf(t, m, 1.0 - m)
		_move_to(p, delta)
		_end(p, ride_velocity + Vector3.UP * Tuning.ZIP_END_POP, true)
		return true

	_move_to(p, delta)
	# Something solid in the way: let go with the ride velocity.
	var target: Vector3 = (line.point_at(t) as Vector3) + Vector3.DOWN * Tuning.ZIP_HANG_OFFSET
	if p.global_position.distance_to(target) > 1.0 and _snap >= Tuning.ZIP_SNAP_TIME:
		_end(p, ride_velocity, true)
		return true

	_feel(p, delta)
	return true


func _tangent(_p) -> Vector3:
	var tng: Vector3 = line.tangent_at(t) if line.has_method("tangent_at") else line.dir()
	return tng * ride_sign


func _move_to(p, delta: float) -> void:
	var target: Vector3 = (line.point_at(t) as Vector3) + Vector3.DOWN * Tuning.ZIP_HANG_OFFSET
	_snap += delta
	if _snap < Tuning.ZIP_SNAP_TIME:
		target = _snap_from.lerp(target, clampf(_snap / Tuning.ZIP_SNAP_TIME, 0.0, 1.0))
	if delta > 0.0:
		p.velocity = (target - p.global_position) / delta
		p.move_and_slide()
	p.velocity = ride_velocity


func _end(p, launch: Vector3, announce: bool) -> void:
	active = false
	line = null
	_cooldown = Tuning.ZIP_REATTACH_COOLDOWN
	p.velocity = launch
	_restore_gun()
	_set_fov(p, 0.0)
	_set_speed_lines(p, false)
	if _whine != null:
		_whine.stop()
	if announce:
		_play(_snap_sfx, 1.0)
	zip_ended.emit(launch)


func _feel(p, _delta: float) -> void:
	var u := clampf(speed / Tuning.ZIP_MAX_SPEED, 0.0, 1.0)
	_set_fov(p, Tuning.ZIP_FOV_KICK * u)
	_set_speed_lines(p, speed > Tuning.ZIP_MAX_SPEED * 0.7)
	if _whine != null:
		_whine.pitch_scale = lerpf(Tuning.ZIP_WHINE_PITCH_MIN, Tuning.ZIP_WHINE_PITCH_MAX, u)


# Hooks ------------------------------------------------------------------------------------------------------

func _pick_pose() -> void:
	var path := "res://scripts/game/anim_tuning.gd"
	if ResourceLoader.exists(path):
		var s = load(path)
		if s is Script and (s as Script).get_script_constant_map().has("STATES"):
			var states = (s as Script).get_script_constant_map()["STATES"]
			if states is Array and states.has("hang"):
				anim_pose = "hang"
				return
	anim_pose = "fall"


func _set_fov(p, amount: float) -> void:
	var kick := _fov_kick_node(p)
	if kick != null:
		kick.set_state_kick("zipline", amount)
	elif "fov_offset" in p:
		p.set("fov_offset", amount)


func _fov_kick_node(p) -> Node:
	if p.camera == null:
		return null
	for c in p.camera.get_children():
		if c.has_method("set_state_kick"):
			return c
	return null


func _set_speed_lines(p, on: bool) -> void:
	for n in p.get_tree().get_nodes_in_group("speed_lines"):
		if n.has_method("set_forced"):
			n.set_forced(on)
		elif "forced" in n:
			n.set("forced", on)


func _shake(amount: float) -> void:
	if not is_inside_tree():
		return
	var s := get_tree().get_first_node_in_group("screen_shake")
	if s != null and s.has_method("add_trauma"):
		s.add_trauma(amount)


func _scale_gun(p) -> void:
	_gun = p.get_tree().get_first_node_in_group("gun")
	if _gun == null or not ("hip_spread_deg" in _gun) or not ("ads_spread_deg" in _gun):
		_gun = null
		return
	_gun_hip = float(_gun.get("hip_spread_deg"))
	_gun_ads = float(_gun.get("ads_spread_deg"))
	_gun_hip_set = _gun_hip * Tuning.ZIP_SPREAD_MULT
	_gun_ads_set = _gun_ads * Tuning.ZIP_SPREAD_MULT
	_gun.set("hip_spread_deg", _gun_hip_set)
	_gun.set("ads_spread_deg", _gun_ads_set)


func _restore_gun() -> void:
	if _gun == null or not is_instance_valid(_gun):
		_gun = null
		return
	# Only undo our own change, in case something else rewrote the spread meanwhile.
	if is_equal_approx(float(_gun.get("hip_spread_deg")), _gun_hip_set):
		_gun.set("hip_spread_deg", _gun_hip)
	if is_equal_approx(float(_gun.get("ads_spread_deg")), _gun_ads_set):
		_gun.set("ads_spread_deg", _gun_ads)
	_gun = null


func _build_sfx() -> void:
	var bus := &"Master"
	if AudioServer.get_bus_index("SFX") >= 0:
		bus = &"SFX"
	# Metallic clack: a bright click over a short low knock.
	var clack := SfxRecipes.mix([SfxRecipes.click(0.03, 2400.0), SfxRecipes.thump(420.0, 180.0, 0.08, 3.0)], [0.0, 0.0])
	_clack = _player_for(clack, bus, -6.0)
	# Cable whine: a steady tone looped, pitch follows speed.
	var whine := SfxRecipes.loopify(SfxRecipes.thump(660.0, 660.0, 0.5, 0.0))
	_whine = _player_for(whine, bus, -20.0)
	# Release snap: a sharp noise tick.
	var snap := SfxRecipes.mix([SfxRecipes.noise_burst(0.04, 7000.0, 4.0, 11), SfxRecipes.click(0.015, 3800.0)], [0.0, 0.0])
	_snap_sfx = _player_for(snap, bus, -8.0)


func _player_for(stream: AudioStream, bus: StringName, db: float) -> AudioStreamPlayer:
	var ap := AudioStreamPlayer.new()
	ap.stream = stream
	ap.bus = bus
	ap.volume_db = db
	add_child(ap)
	return ap


func _play(ap: AudioStreamPlayer, pitch: float) -> void:
	if ap == null or ap.stream == null or not ap.is_inside_tree():
		return
	ap.pitch_scale = pitch
	ap.play()
