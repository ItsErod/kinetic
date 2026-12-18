## Autoload or static utility: DamageTypes
extends RefCounted
class_name DamageTypes

enum Type { BULLET, EXPLOSIVE, FALL, MELEE, ENERGY }
enum ArmorClass { LIGHT, MEDIUM, HEAVY }

const SAFE_FALL_SPEED := 12.0

const _MULTIPLIERS := {
	ArmorClass.LIGHT: {
		Type.BULLET: 1.0,
		Type.EXPLOSIVE: 1.0,
		Type.FALL: 1.0,
		Type.MELEE: 1.0,
		Type.ENERGY: 1.0,
	},
	ArmorClass.MEDIUM: {
		Type.BULLET: 0.75,
		Type.EXPLOSIVE: 0.85,
		Type.FALL: 0.9,
		Type.MELEE: 0.8,
		Type.ENERGY: 0.95,
	},
	ArmorClass.HEAVY: {
		Type.BULLET: 0.5,
		Type.EXPLOSIVE: 0.7,
		Type.FALL: 0.8,
		Type.MELEE: 0.6,
		Type.ENERGY: 1.1,
	},
}

static func multiplier(type: Type, armor_class: ArmorClass) -> float:
	var table: Dictionary = _MULTIPLIERS[armor_class]
	if table.has(type):
		return table[type]
	return 1.0

static func name_of(type: Type) -> String:
	match type:
		Type.BULLET:
			return "Bullet"
		Type.EXPLOSIVE:
			return "Explosive"
		Type.FALL:
			return "Fall"
		Type.MELEE:
			return "Melee"
		Type.ENERGY:
			return "Energy"
	return "Unknown"

static func color_of(type: Type) -> Color:
	match type:
		Type.BULLET:
			return Color(1.0, 0.8, 0.2)
		Type.EXPLOSIVE:
			return Color(1.0, 0.4, 0.1)
		Type.FALL:
			return Color(0.6, 0.6, 0.6)
		Type.MELEE:
			return Color(0.9, 0.2, 0.2)
		Type.ENERGY:
			return Color(0.3, 0.8, 1.0)
	return Color.WHITE

static func apply(amount: float, type: Type, armor_class: ArmorClass) -> float:
	return amount * multiplier(type, armor_class)

static func fall_damage(speed: float) -> float:
	if speed <= SAFE_FALL_SPEED:
		return 0.0
	return (speed - SAFE_FALL_SPEED) * 1.5
