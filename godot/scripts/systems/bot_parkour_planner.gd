## Pure maths helper for bot parkour planning. Static only, no scene nodes.
extends RefCounted

const _TUNING := preload("res://scripts/tuning.gd")

const GRAVITY: float = 32.0
const SPRINT_SPEED: float = 9.4
const JUMP_SPEED: float = 7.8
const WALL_RUN_MIN_SPEED: float = 6.4
const WALL_RUN_HOLD: float = 0.62
const MANTLE_LOW: float = 1.15
const MANTLE_HIGH: float = 2.2
const SLIDE_MIN_ENTER: float = 6.2

static func _c(name: String, fallback: float) -> float:
	var inst: RefCounted = _TUNING.new()
	if inst.has_method("get_script_constant_map"):
		var cm: Dictionary = inst.get_script_constant_map()
		if cm.has(name):
			return float(cm[name])
	return fallback

static func jump_reach(speed: float) -> float:
	return 2.0 * JUMP_SPEED / GRAVITY * speed

static func can_jump(gap: float, height_diff: float, speed: float) -> bool:
	if height_diff > 1.0 or height_diff < -6.0:
		return false
	if gap <= 0.0:
		return true
	return gap <= jump_reach(speed)

static func can_wallrun(speed: float, wall_length: float) -> bool:
	if speed < WALL_RUN_MIN_SPEED:
		return false
	return wall_length <= SPRINT_SPEED * WALL_RUN_HOLD * 1.5

static func can_mantle(height: float) -> bool:
	return height >= MANTLE_LOW and height <= MANTLE_HIGH

static func should_slide(speed: float, ceiling: float) -> bool:
	if speed < SLIDE_MIN_ENTER:
		return false
	return ceiling < 2.0

static func classify_move(from: Vector3, to: Vector3, speed: float, wall_nearby: bool, ceiling: float = 99.0) -> String:
	var dx: float = to.x - from.x
	var dz: float = to.z - from.z
	var gap: float = sqrt(dx * dx + dz * dz)
	var height_diff: float = to.y - from.y
	if gap < 0.05:
		return "walk"
	if height_diff > MANTLE_LOW and height_diff <= MANTLE_HIGH and gap < 1.2:
		return "mantle"
	if height_diff > 1.0:
		return "none"
	if height_diff < -6.0:
		return "none"
	if gap > jump_reach(speed):
		if wall_nearby and can_wallrun(speed, gap):
			return "wallrun"
		return "none"
	if should_slide(speed, ceiling):
		return "slide"
	if height_diff < -1.0 and gap < 1.5:
		return "vault"
	return "jump"

static func self_test() -> bool:
	if absf(jump_reach(9.4) - (2.0 * 7.8 / 32.0 * 9.4)) > 0.01:
		return false
	if not can_jump(2.0, 0.5, 9.4):
		return false
	if can_jump(50.0, 0.0, 9.4):
		return false
	if not can_mantle(1.5):
		return false
	if can_mantle(3.0):
		return false
	if not should_slide(7.0, 1.5):
		return false
	if should_slide(5.0, 1.5):
		return false
	if classify_move(Vector3.ZERO, Vector3(1.0, 0.0, 0.0), 9.4, false) != "walk":
		return false
	if classify_move(Vector3.ZERO, Vector3(3.0, 0.0, 0.0), 9.4, false) != "jump":
		return false
	if classify_move(Vector3.ZERO, Vector3(0.5, 1.5, 0.0), 9.4, false) != "mantle":
		return false
	if classify_move(Vector3.ZERO, Vector3(30.0, 0.0, 0.0), 9.4, true) != "wallrun":
		return false
	if classify_move(Vector3.ZERO, Vector3(30.0, 0.0, 0.0), 9.4, false) != "none":
		return false
	return true
