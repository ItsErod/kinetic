## LedgeMath: pure static helpers for vault and mantle classification.
## Wire as: static class, call LedgeMath.classify(h) etc. No node needed.

class_name LedgeMath
extends RefCounted


## Classify a ledge height into a movement type.
static func classify(height: float) -> String:
	if height < 0.4:
		return "none"
	if height <= 1.2:
		return "vault"
	if height <= 2.4:
		return "mantle"
	if height <= 5.0:
		return "climb"
	return "none"


## Check whether there is enough head room above the player.
static func clearance_ok(head_room: float, needed: float = 1.8) -> bool:
	return head_room >= needed


## Pull-up duration in seconds, scaled by ledge height.
static func pull_up_time(height: float) -> float:
	var h := clampf(height, 0.4, 5.0)
	var t := 0.35 + (h - 0.4) / (5.0 - 0.4) * (0.6 - 0.35)
	return clampf(t, 0.35, 0.6)


## Build a fan of ray directions around a forward vector.
static func ray_fan(origin: Vector3, forward: Vector3, count: int = 5, spread_deg: float = 20.0) -> Array[Vector3]:
	var dirs: Array[Vector3] = []
	if count <= 0:
		return dirs
	var fwd := forward.normalized()
	if fwd == Vector3.ZERO:
		fwd = Vector3.FORWARD
	var up := Vector3.UP
	var right := fwd.cross(up).normalized()
	if right == Vector3.ZERO:
		right = Vector3.RIGHT
	var total := deg_to_rad(spread_deg)
	for i in count:
		var t: float = 0.0
		if count > 1:
			t = float(i) / float(count - 1) - 0.5
		var angle := t * total
		var d := fwd.rotated(right, angle).normalized()
		dirs.append(d)
	return dirs
