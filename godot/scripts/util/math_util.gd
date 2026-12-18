extends RefCounted

## Math utility functions

static func remap(v: float, a1: float, a2: float, b1: float, b2: float) -> float:
	if a1 == a2:
		return b1
	return b1 + (v - a1) * (b2 - b1) / (a2 - a1)

## Smoothly interpolates between two values using exponential decay.
static func damp(current: float, target: float, smoothing: float, delta: float) -> float:
	return current + (target - current) * (1.0 - exp(-smoothing * delta))

## Smoothly interpolates between two Vector3 values using exponential decay.
static func damp_vec3(current: Vector3, target: Vector3, smoothing: float, delta: float) -> Vector3:
	var x = damp(current.x, target.x, smoothing, delta)
	var y = damp(current.y, target.y, smoothing, delta)
	var z = damp(current.z, target.z, smoothing, delta)
	return Vector3(x, y, z)

## Wraps an angle to the range [-PI, PI].
static func wrap_angle(a: float) -> float:
	while a > PI:
		a -= 2.0 * PI
	while a < -PI:
		a += 2.0 * PI
	return a

## Approaches a target value by a specified step without overshooting.
static func approach(current: float, target: float, step: float) -> float:
	if current < target:
		return min(current + step, target)
	elif current > target:
		return max(current - step, target)
	else:
		return target

## Projects a vector onto a plane defined by its normal.
static func project_on_plane(v: Vector3, normal: Vector3) -> Vector3:
	var dot = v.dot(normal)
	return v - normal * dot

## Normalizes a vector safely, returning a fallback if the vector is zero-length.
static func safe_normalize(v: Vector3, fallback := Vector3.ZERO) -> Vector3:
	if v.length_squared() > 0:
		return v.normalized()
	else:
		return fallback

## Extracts the horizontal component of a Vector3.
static func horizontal(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)
