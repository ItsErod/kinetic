## TTK calculator. Pure math, no scene access. Use as: TtkCalculator.shots_to_kill(100.0, 25.0)
class_name TtkCalculator
extends RefCounted


## Number of shots needed to reduce health to zero or below.
static func shots_to_kill(health: float, dmg: float) -> int:
	if health <= 0.0:
		return 0
	if dmg <= 0.0:
		return 0
	return int(ceil(health / dmg))


## Seconds to kill. First shot is instant, then one shot per 60/rpm seconds.
static func seconds_to_kill(health: float, dmg: float, rpm: float) -> float:
	if health <= 0.0:
		return 0.0
	if dmg <= 0.0 or rpm <= 0.0:
		return INF
	var shots := shots_to_kill(health, dmg)
	if shots <= 0:
		return 0.0
	var interval := 60.0 / rpm
	return float(shots - 1) * interval


## Distance falloff multiplier. 1.0 at or before start, min_mult at or past end.
static func falloff(dist: float, start: float = 25.0, end: float = 50.0, min_mult: float = 0.7) -> float:
	if end <= start:
		return 1.0
	if dist <= start:
		return 1.0
	if dist >= end:
		return min_mult
	var t := (dist - start) / (end - start)
	return 1.0 - (1.0 - min_mult) * t


## Build a kill table with body_only, head_only, and mixed (50/50) TTKs.
static func kill_table(health: float, body: float, head: float, rpm: float) -> Dictionary:
	var body_ttk := seconds_to_kill(health, body, rpm)
	var head_ttk := seconds_to_kill(health, head, rpm)
	var mixed_dmg := (body + head) * 0.5
	var mixed_ttk := seconds_to_kill(health, mixed_dmg, rpm)
	return {
		"body_only": body_ttk,
		"head_only": head_ttk,
		"mixed": mixed_ttk,
	}
