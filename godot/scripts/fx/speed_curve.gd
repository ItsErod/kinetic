extends RefCounted

## Class to calculate speed-related effects like intensity and field of view bonus.

static func intensity(speed: float, min_speed: float = 10.0, max_speed: float = 20.0) -> float:
	"""
	Calculates the intensity value based on speed using a smoothstep function.
	Returns a value between 0 and 1.
	"""
	if speed < min_speed:
		return 0.0
	elif speed > max_speed:
		return 1.0
	else:
		var t := (speed - min_speed) / (max_speed - min_speed)
		return t * t * (3.0 - 2.0 * t)

## Calculates the field of view bonus based on speed.
static func fov_bonus(speed: float, max_bonus: float = 8.0) -> float:
	"""
	Calculates the field of view bonus based on speed.
	Returns a value between 0 and max_bonus.
	"""
	return intensity(speed) * max_bonus
