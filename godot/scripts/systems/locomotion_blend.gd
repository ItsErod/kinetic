## Pure helper for locomotion blend math. Attach as a static utility (no node needed).

extends RefCounted


static func direction_weights(vel_local: Vector3) -> Dictionary:
	var fwd := -vel_local.z
	var right := vel_local.x
	var speed := Vector2(fwd, right).length()
	var idle_w := 1.0
	if speed > 0.15:
		idle_w = clampf((speed - 0.15) / (2.0 - 0.15), 0.0, 1.0)
	idle_w = 1.0 - idle_w
	if speed < 0.001:
		return {
			"forward": 0.0,
			"back": 0.0,
			"left": 0.0,
			"right": 0.0,
			"idle": 1.0,
		}
	var angle := atan2(right, fwd)
	var w_fwd := maxf(0.0, cos(angle))
	var w_back := maxf(0.0, -cos(angle))
	var w_right := maxf(0.0, sin(angle))
	var w_left := maxf(0.0, -sin(angle))
	var total: float = w_fwd + w_back + w_right + w_left
	if total > 0.0:
		w_fwd /= total
		w_back /= total
		w_right /= total
		w_left /= total
	var move_w := 1.0 - idle_w
	return {
		"forward": w_fwd * move_w,
		"back": w_back * move_w,
		"left": w_left * move_w,
		"right": w_right * move_w,
		"idle": idle_w,
	}


static func stride_scale(speed: float, base_speed: float = 4.6) -> float:
	if base_speed <= 0.0:
		return 1.0
	return clampf(speed / base_speed, 0.5, 1.8)


static func lean_angles(vel_local: Vector3, accel_local: Vector3, max_deg: float = 8.0) -> Vector2:
	var max_rad := deg_to_rad(max_deg)
	var accel_len := accel_local.length()
	if accel_len < 0.001:
		return Vector2.ZERO
	var accel_norm := accel_local / accel_len
	var pitch := -accel_norm.z * max_rad
	var roll := accel_norm.x * max_rad
	return Vector2(pitch, roll)


static func turn_in_place_needed(yaw_diff: float, threshold_deg: float = 55.0) -> bool:
	var d := fposmod(yaw_diff, TAU)
	if d > PI:
		d = TAU - d
	return rad_to_deg(d) > threshold_deg


static func self_test() -> bool:
	var w := direction_weights(Vector3(0.0, 0.0, -1.0))
	if absf(w["forward"] - 1.0) > 0.01:
		return false
	if absf(w["idle"] - 0.0) > 0.01:
		return false
	var w2 := direction_weights(Vector3.ZERO)
	if absf(w2["idle"] - 1.0) > 0.01:
		return false
	var s := stride_scale(4.6)
	if absf(s - 1.0) > 0.01:
		return false
	var s2 := stride_scale(10.0)
	if absf(s2 - 1.8) > 0.01:
		return false
	var s3 := stride_scale(1.0)
	if absf(s3 - 0.5) > 0.01:
		return false
	var l := lean_angles(Vector3.ZERO, Vector3(0.0, 0.0, -1.0))
	if absf(l.x - deg_to_rad(8.0)) > 0.01:
		return false
	if absf(l.y) > 0.01:
		return false
	if not turn_in_place_needed(deg_to_rad(60.0)):
		return false
	if turn_in_place_needed(deg_to_rad(10.0)):
		return false
	return true
