## Optional helper: attach as a child of any node or call statically; no wiring required.
extends RefCounted

## Solves a two-bone IK chain. Returns mid joint, end joint, and reachability.
static func solve(root: Vector3, target: Vector3, pole: Vector3, len_a: float, len_b: float) -> Dictionary:
	var to_target: Vector3 = target - root
	var dist: float = to_target.length()
	var max_reach: float = len_a + len_b
	var min_reach: float = absf(len_a - len_b)
	var reachable: bool = dist <= max_reach and dist >= min_reach
	var clamped_dist: float = clampf(dist, min_reach, max_reach)
	var dir: Vector3 = to_target.normalized() if dist > 0.0001 else Vector3.UP
	var end: Vector3 = root + dir * clamped_dist
	var mid: Vector3 = _compute_mid(root, end, pole, len_a, len_b)
	return {"mid": mid, "end": end, "reachable": reachable}


## Computes the mid joint position using the pole hint for bend direction.
static func _compute_mid(root: Vector3, end: Vector3, pole: Vector3, len_a: float, len_b: float) -> Vector3:
	var to_end: Vector3 = end - root
	var d: float = to_end.length()
	if d < 0.0001:
		return root + pole.normalized() * len_a
	var dir: Vector3 = to_end / d
	var a: float = len_a
	var b: float = len_b
	var h_sq: float = a * a - (d * 0.5 + (a * a - b * b) / (2.0 * d)) * (d * 0.5 + (a * a - b * b) / (2.0 * d))
	if h_sq < 0.0:
		h_sq = 0.0
	var h: float = sqrt(h_sq)
	var perp: Vector3 = _perp_basis(dir, pole)
	var mid: Vector3 = root + dir * (d * 0.5 + (a * a - b * b) / (2.0 * d)) + perp * h
	return mid


## Returns a unit vector perpendicular to dir, biased toward pole.
static func _perp_basis(dir: Vector3, pole: Vector3) -> Vector3:
	var ref: Vector3 = Vector3.UP
	if absf(dir.dot(ref)) > 0.99:
		ref = Vector3.RIGHT
	var perp1: Vector3 = dir.cross(ref).normalized()
	var perp2: Vector3 = dir.cross(perp1).normalized()
	var pole_perp: Vector3 = pole - dir * pole.dot(dir)
	if pole_perp.length() < 0.0001:
		return perp1
	var result: Vector3 = perp1 * pole_perp.dot(perp1) + perp2 * pole_perp.dot(perp2)
	if result.length() < 0.0001:
		return perp1
	return result.normalized()


## Returns two Basis values for bone A and bone B using looking_at style orientation.
static func bend_rotations(root: Vector3, mid: Vector3, end: Vector3, up: Vector3) -> Array:
	var basis_a: Basis = _look_basis(root, mid, up)
	var basis_b: Basis = _look_basis(mid, end, up)
	return [basis_a, basis_b]


## Builds a Basis that looks from origin toward target with the given up vector.
static func _look_basis(origin: Vector3, target: Vector3, up: Vector3) -> Basis:
	var dir: Vector3 = target - origin
	if dir.length() < 0.0001:
		return Basis.IDENTITY
	dir = dir.normalized()
	var ref: Vector3 = up
	if absf(dir.dot(ref)) > 0.99:
		ref = Vector3.RIGHT
	var x: Vector3 = dir.cross(ref).normalized()
	var y: Vector3 = x.cross(dir).normalized()
	return Basis(x, y, dir)


## Runs known triangle checks and returns true if all pass.
static func self_test() -> bool:
	var root: Vector3 = Vector3.ZERO
	var target: Vector3 = Vector3(5.0, 0.0, 0.0)
	var pole: Vector3 = Vector3(0.0, 1.0, 0.0)
	var len_a: float = 3.0
	var len_b: float = 4.0
	var result: Dictionary = solve(root, target, pole, len_a, len_b)
	if not result["reachable"]:
		return false
	var mid: Vector3 = result["mid"]
	var end: Vector3 = result["end"]
	var d_root_mid: float = mid.distance_to(root)
	var d_mid_end: float = end.distance_to(mid)
	var d_root_end: float = end.distance_to(root)
	if absf(d_root_mid - len_a) > 0.01:
		return false
	if absf(d_mid_end - len_b) > 0.01:
		return false
	if absf(d_root_end - 5.0) > 0.01:
		return false
	var mid_y: float = mid.y
	if mid_y < 0.0:
		return false
	var target2: Vector3 = Vector3(1.0, 0.0, 0.0)
	var result2: Dictionary = solve(root, target2, pole, len_a, len_b)
	if result2["reachable"]:
		return false
	var target3: Vector3 = Vector3(10.0, 0.0, 0.0)
	var result3: Dictionary = solve(root, target3, pole, len_a, len_b)
	if result3["reachable"]:
		return false
	var end3: Vector3 = result3["end"]
	if absf(end3.distance_to(root) - 7.0) > 0.01:
		return false
	return true
