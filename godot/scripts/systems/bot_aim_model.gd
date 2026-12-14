## Pure helper (static) for bot aim math. Include via preload or class_name.
class_name BotAimModel
extends RefCounted


static func reaction_time(difficulty: float, seed: int = 0) -> float:
	var d: float = clampf(difficulty, 0.0, 1.0)
	var base: float = lerp(0.6, 0.2, d)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var jitter: float = rng.randf_range(-0.05, 0.05)
	return maxf(0.05, base + jitter)


static func aim_error_deg(difficulty: float, distance: float, target_speed: float, moving_self: bool) -> float:
	var d: float = clampf(difficulty, 0.0, 1.0)
	var base: float = lerp(4.0, 0.8, d)
	var dist_factor: float = 1.0 + distance * 0.01
	var speed_factor: float = 1.0 + target_speed * 0.02
	var move_factor: float = 1.3 if moving_self else 1.0
	return base * dist_factor * speed_factor * move_factor


static func apply_error(direction: Vector3, error_deg: float, rng: RandomNumberGenerator) -> Vector3:
	var dir := direction.normalized()
	if dir == Vector3.ZERO:
		return dir
	var max_rad: float = deg_to_rad(error_deg)
	var u: float = rng.randf_range(0.0, 1.0)
	var theta: float = rng.randf_range(0.0, TAU)
	var phi: float = acos(1.0 - u * (1.0 - cos(max_rad)))
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.99:
		up = Vector3.RIGHT
	var t := dir.cross(up).normalized()
	var b := dir.cross(t)
	var out := dir * cos(phi) + t * sin(phi) * cos(theta) + b * sin(phi) * sin(theta)
	return out.normalized()


static func burst_length(difficulty: float, rng: RandomNumberGenerator) -> int:
	var d: float = clampf(difficulty, 0.0, 1.0)
	var min_shots: int = int(lerp(3.0, 5.0, d))
	var max_shots: int = int(lerp(8.0, 6.0, d))
	if min_shots > max_shots:
		var tmp: int = min_shots
		min_shots = max_shots
		max_shots = tmp
	return rng.randi_range(min_shots, max_shots)


static func hit_probability(error_deg: float, distance: float, target_radius: float = 0.3) -> float:
	if distance <= 0.0:
		return 1.0
	var error_rad: float = deg_to_rad(error_deg)
	var spread_radius: float = tan(error_rad) * distance
	var ratio: float = target_radius / maxf(spread_radius, 0.001)
	return clampf(ratio * ratio, 0.0, 1.0)


static func self_test() -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var rt: float = reaction_time(0.5, 12345)
	if rt < 0.1 or rt > 0.7:
		return false
	var err: float = aim_error_deg(0.5, 10.0, 2.0, false)
	if err < 0.5 or err > 10.0:
		return false
	var dir := Vector3.FORWARD
	var out := apply_error(dir, 5.0, rng)
	if out.length_squared() < 0.9 or out.length_squared() > 1.1:
		return false
	var angle: float = dir.angle_to(out)
	if angle > deg_to_rad(5.0) + 0.01:
		return false
	var bl: int = burst_length(0.5, rng)
	if bl < 3 or bl > 8:
		return false
	var p: float = hit_probability(5.0, 10.0, 0.3)
	if p < 0.0 or p > 1.0:
		return false
	return true
