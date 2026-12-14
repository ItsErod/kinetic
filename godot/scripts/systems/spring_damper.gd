## Pure static spring damper helpers for sway and recoil.
extends RefCounted

const EPS := 1e-6

static func damping_for(stiffness: float, ratio: float = 1.0) -> float:
	if stiffness <= 0.0:
		return 0.0
	return ratio * 2.0 * sqrt(stiffness)

static func step_float(value: float, velocity: float, target: float, stiffness: float, damping: float, delta: float) -> Vector2:
	if delta <= 0.0:
		return Vector2(value, velocity)
	var steps := int(ceil(delta / 0.0166667))
	if steps < 1:
		steps = 1
	var h := delta / float(steps)
	var v := value
	var vel := velocity
	for i in steps:
		var acc := stiffness * (target - v) - damping * vel
		vel += acc * h
		v += vel * h
	return Vector2(v, vel)

static func step_vec3(value: Vector3, velocity: Vector3, target: Vector3, stiffness: float, damping: float, delta: float) -> Array:
	if delta <= 0.0:
		return [value, velocity]
	var steps := int(ceil(delta / 0.0166667))
	if steps < 1:
		steps = 1
	var h := delta / float(steps)
	var v := value
	var vel := velocity
	for i in steps:
		var acc := stiffness * (target - v) - damping * vel
		vel += acc * h
		v += vel * h
	return [v, vel]

static func step_quat(q: Quaternion, angular_velocity: Vector3, target: Quaternion, stiffness: float, damping: float, delta: float) -> Array:
	if delta <= 0.0:
		return [q, angular_velocity]
	var steps := int(ceil(delta / 0.0166667))
	if steps < 1:
		steps = 1
	var h := delta / float(steps)
	var cur := q
	var av := angular_velocity
	for i in steps:
		var err := _quat_error(cur, target)
		var acc := stiffness * err - damping * av
		av += acc * h
		cur = _quat_add(cur, av * h)
	return [cur, av]

static func _quat_error(a: Quaternion, b: Quaternion) -> Vector3:
	var d := Vector3(a.x, a.y, a.z) - Vector3(b.x, b.y, b.z)
	var s := a.w - b.w
	if s < 0.0:
		d = -d
		s = -s
	if s < EPS:
		return d
	return d / s

static func _quat_add(q: Quaternion, w: Vector3) -> Quaternion:
	var r := Quaternion(q.w, q.x, q.y, q.z)
	var dq := Quaternion(1.0, w.x, w.y, w.z)
	var out := r * dq
	out = out.normalized()
	return out

static func self_test() -> bool:
	var stiffness := 100.0
	var damping := damping_for(stiffness, 1.0)
	var v := 0.0
	var vel := 0.0
	var t := 0.0
	var dt := 1.0 / 60.0
	while t < 3.0:
		var r := step_float(v, vel, 1.0, stiffness, damping, dt)
		v = r.x
		vel = r.y
		t += dt
	return absf(v - 1.0) < 0.001
