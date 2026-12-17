## This script calculates scores for spawn positions based on proximity to enemies and allies.
extends RefCounted

## Calculates the score for a given spawn position considering enemies, allies, and team side.
static func score(spawn: Vector3, enemies: Array[Vector3], allies: Array[Vector3], team_side_x: float) -> float:
	var enemy_score = 0.0
	for enemy in enemies:
		var dist = spawn.distance_to(enemy)
		if dist < 40.0:
			dist = 40.0
		enemy_score += 1.0 / dist

	var ally_score = 0.0
	for ally in allies:
		ally_score += spawn.distance_to(ally)

	var side_score = 0.0
	if spawn.x * team_side_x > 0.0:
		side_score = 1.0

	return enemy_score + ally_score * 0.5 + side_score * 0.2

## Finds the best spawn index from an array of spawn positions by calculating their scores.
static func best(spawns: Array[Vector3], enemies: Array[Vector3], allies: Array[Vector3], side: float) -> int:
	if spawns.size() == 0:
		return -1

	var best_index = 0
	var best_score = score(spawns[0], enemies, allies, side)

	for i in range(1, spawns.size()):
		var current_score = score(spawns[i], enemies, allies, side)
		if current_score > best_score:
			best_score = current_score
			best_index = i

	return best_index
