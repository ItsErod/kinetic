## Pure helper (static) for bots choosing cover.
extends RefCounted


static func score_point(candidate: Vector3, self_pos: Vector3, enemies: Array, space: PhysicsDirectSpaceState3D = null, max_distance: float = 25.0) -> float:
	var score := 0.0

	# Exposure: for each enemy, ray from enemy eye to candidate chest.
	if space != null:
		for enemy in enemies:
			var enemy_pos: Vector3 = enemy
			var eye := enemy_pos + Vector3(0.0, 1.6, 0.0)
			var chest := candidate + Vector3(0.0, 1.0, 0.0)
			var to := chest - eye
			var dist := to.length()
			if dist < 0.001:
				score += 1.0
				continue
			var from := eye
			var to_end := chest
			var query := PhysicsRayQueryParameters3D.create(from, to_end)
			var hit := space.intersect_ray(query)
			if hit.is_empty():
				score -= 1.0
			else:
				score += 1.0
	else:
		# No space: skip rays, assume neutral exposure.
		pass

	# Distance from self: closer is better, linear to max_distance.
	var self_dist := candidate.distance_to(self_pos)
	var self_score := 1.0 - clampf(self_dist / max_distance, 0.0, 1.0)
	score += self_score * 2.0

	# Distance to nearest enemy: prefer 12 to 40 m, penalize below 6 m.
	var nearest := INF
	for enemy in enemies:
		var d: float = candidate.distance_to(enemy)
		if d < nearest:
			nearest = d
	if nearest < INF:
		if nearest < 6.0:
			score -= 1.5
		elif nearest < 12.0:
			score -= 0.5
		elif nearest <= 40.0:
			score += 1.0
		else:
			score -= 0.5

	return score


static func best_point(candidates: PackedVector3Array, self_pos: Vector3, enemies: Array, space: PhysicsDirectSpaceState3D = null) -> int:
	if candidates.size() == 0:
		return -1
	var best_idx := -1
	var best_score := -INF
	for i in range(candidates.size()):
		var s: float = score_point(candidates[i], self_pos, enemies, space)
		if s > best_score:
			best_score = s
			best_idx = i
	return best_idx


static func self_test() -> bool:
	# Test with no space (skip rays).
	var self_pos := Vector3(0.0, 0.0, 0.0)
	var enemies := [Vector3(10.0, 0.0, 0.0), Vector3(20.0, 0.0, 0.0)]
	var candidates := PackedVector3Array([
		Vector3(5.0, 0.0, 0.0),
		Vector3(15.0, 0.0, 0.0),
		Vector3(3.0, 0.0, 0.0),
	])
	var idx := best_point(candidates, self_pos, enemies, null)
	if idx < 0 or idx >= candidates.size():
		return false

	# The closest candidate (3m from self) should score well on distance.
	# Enemy at 10m: nearest is 7m (10-3), which is below 12 so -0.5 penalty.
	# Enemy at 20m: nearest is 17m, in 12-40 range so +1.0.
	# Actually nearest enemy to (3,0,0) is 7m (to enemy at 10).
	# self_dist = 3, self_score = 1 - 3/25 = 0.88, *2 = 1.76
	# nearest = 7, below 12 but above 6, so -0.5
	# Total = 0 + 1.76 - 0.5 = 1.26

	# Candidate at (5,0,0): self_dist=5, self_score=1-5/25=0.8, *2=1.6
	# nearest enemy = 5 (to enemy at 10), below 6, so -1.5
	# Total = 0 + 1.6 - 1.5 = 0.1

	# Candidate at (15,0,0): self_dist=15, self_score=1-15/25=0.6, *2=1.2
	# nearest enemy = 5 (to enemy at 20), below 6, so -1.5
	# Total = 0 + 1.2 - 1.5 = -0.3

	# So best should be index 0 (score 1.26) or index 2 (score 1.26).
	# Index 0: 1.26, Index 2: 1.26. Tie, first wins.
	if idx != 0:
		return false

	# Test empty candidates.
	var empty := PackedVector3Array()
	if best_point(empty, self_pos, enemies, null) != -1:
		return false

	# Test single candidate.
	var single := PackedVector3Array([Vector3(1.0, 0.0, 0.0)])
	if best_point(single, self_pos, enemies, null) != 0:
		return false

	return true
