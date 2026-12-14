extends RefCounted
## Pure static TTK math helper. No scene wiring needed; call from anywhere.


static func shots_to_kill(health: float, damage: float, mult: float = 1.0) -> int:
	if health <= 0.0:
		return 0
	var d: float = damage * mult
	if d <= 0.0:
		return 0
	return int(ceil(health / d))


static func ttk_seconds(health: float, damage: float, rpm: float, mult: float = 1.0) -> float:
	var shots: int = shots_to_kill(health, damage, mult)
	if shots <= 1:
		return 0.0
	if rpm <= 0.0:
		return INF
	return float(shots - 1) * 60.0 / rpm


static func damage_for_ttk(health: float, rpm: float, target_s: float, mult: float = 1.0) -> float:
	if health <= 0.0 or rpm <= 0.0:
		return 0.0
	if target_s <= 0.0:
		return health
	var shots: int = int(ceil(target_s * rpm / 60.0)) + 1
	if shots <= 1:
		return health
	var d: float = health / float(shots)
	if mult != 0.0:
		d /= mult
	return d
