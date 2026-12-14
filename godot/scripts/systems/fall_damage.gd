## Fall damage curve: pure static logic, no scene nodes required.
## Wire as: autoload or plain class_name FallDamage (RefCounted).

class_name FallDamage
extends RefCounted

## Height (m) below which no damage is dealt.
const SAFE_HEIGHT: float = 9.0
## Height (m) at which damage reaches the max non-lethal value.
const MAX_DAMAGE_HEIGHT: float = 20.0
## Height (m) at which the drop becomes lethal.
const LETHAL_HEIGHT: float = 24.0
## Maximum non-lethal damage value.
const MAX_DAMAGE: float = 90.0
## Damage value used for lethal drops.
const LETHAL_DAMAGE: float = 999.0
## Default gravity (m/s^2) for speed-to-height estimation.
const DEFAULT_GRAVITY: float = 9.8


## Returns damage for a drop of the given height in meters.
## Zero under SAFE_HEIGHT, linear 0..MAX_DAMAGE from SAFE_HEIGHT to MAX_DAMAGE_HEIGHT,
## LETHAL_DAMAGE at LETHAL_HEIGHT or above. Rolled/slid landings halve the value,
## but the lethal value is never halved.
static func damage_for_drop(height_m: float, rolled: bool = false) -> float:
	if height_m <= SAFE_HEIGHT:
		return 0.0
	if height_m >= LETHAL_HEIGHT:
		return LETHAL_DAMAGE
	var t: float = clampf((height_m - SAFE_HEIGHT) / (MAX_DAMAGE_HEIGHT - SAFE_HEIGHT), 0.0, 1.0)
	var dmg: float = t * MAX_DAMAGE
	if rolled:
		dmg *= 0.5
	return dmg


## Estimates the drop height (m) from a vertical velocity (m/s) and gravity.
## Uses h = v^2 / (2g). Returns 0 for non-positive inputs.
static func drop_from_speed(vy: float, g: float = DEFAULT_GRAVITY) -> float:
	if vy <= 0.0 or g <= 0.0:
		return 0.0
	return (vy * vy) / (2.0 * g)
