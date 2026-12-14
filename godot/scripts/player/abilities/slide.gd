extends Node
## Slide ability: crouch at speed on the ground to slide with a burst, slope boost and
## slow friction. Jump cancels the slide and keeps momentum.

const Tuning = preload("res://scripts/tuning.gd")

var sliding := false
var t := 0.0
var _was_on_floor := true


func physics(p, delta: float) -> bool:
	var on_floor: bool = p.is_on_floor()
	var just_landed := on_floor and not _was_on_floor
	_was_on_floor = on_floor

	if not sliding:
		var crouch_trigger := Input.is_action_just_pressed("crouch") \
			or (just_landed and Input.is_action_pressed("crouch"))
		if on_floor and crouch_trigger and p.horizontal_speed() >= Tuning.SLIDE_MIN_ENTER:
			var horiz := Vector3(p.velocity.x, 0.0, p.velocity.z)
			if horiz.length_squared() > 0.0001:
				p.velocity += horiz.normalized() * Tuning.SLIDE_BURST
			p.set_crouched(true)
			sliding = true
			t = 0.0
			_emit(p, "slide_started")
		else:
			return false

	t += delta

	# Friction on horizontal velocity
	var h := Vector3(p.velocity.x, 0.0, p.velocity.z)
	h -= h * Tuning.SLIDE_FRICTION * delta
	p.velocity.x = h.x
	p.velocity.z = h.z

	if on_floor:
		var n: Vector3 = p.get_floor_normal()
		if n.y < 0.999:
			var g := Vector3.DOWN
			var downhill := g - n * g.dot(n)
			if downhill.length_squared() > 0.000001:
				downhill = downhill.normalized()
				p.velocity += downhill * Tuning.SLIDE_SLOPE_ACCEL * delta * (1.0 - n.y) * 4.0
	else:
		p.velocity.y -= Tuning.GRAVITY * delta

	p.camera_roll = deg_to_rad(-4.0)

	# Slide hop: only from the ground (or coyote), keeps horizontal speed plus a small boost.
	if (on_floor or p.coyote > 0.0) and p.consume_jump():
		_slide_hop(p)
		_end(p)
		# Move here so the normal ground move does not apply a frame of friction.
		p.move_and_slide()
		return true

	if p.horizontal_speed() < Tuning.SLIDE_MIN_KEEP \
			or t > Tuning.SLIDE_MAX_TIME \
			or not Input.is_action_pressed("crouch"):
		_end(p)
		return false

	p.move_and_slide()
	return true


func _end(p) -> void:
	var was_sliding := sliding
	sliding = false
	if was_sliding:
		_emit(p, "slide_ended")
	p.set_crouched(Input.is_action_pressed("crouch"))
	p.camera_roll = 0.0


func _slide_hop(p) -> void:
	var h := Vector3(p.velocity.x, 0.0, p.velocity.z)
	var speed: float = h.length()
	if speed > 0.0001:
		# Boost up to the cap, but never take away speed the player already has.
		var hop_speed: float = max(speed, min(speed + Tuning.SLIDE_HOP_BOOST, Tuning.SLIDE_HOP_MAX_SPEED))
		h = h / speed * hop_speed
		p.velocity.x = h.x
		p.velocity.z = h.z
	p.velocity.y = Tuning.JUMP_SPEED


func _emit(p, sig: String, args: Array = []) -> void:
	if p != null and p.has_signal(sig):
		p.callv("emit_signal", [sig, p] + args)
