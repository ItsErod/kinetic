extends Node
## KINETIC bot pathfinding tuner (G966). Holds pathfinding settings per bot type (speed, obstacle avoidance radius,
## path smoothing) and pushes them to bots. Bots join the group "bot_pathfinding" and, optionally, a type group such
## as "bot_type_rifle". A bot receives settings through apply_pathfinding(settings: Dictionary) when it has that
## method, otherwise through matching properties (move_speed, avoidance_radius, path_smoothing) when they exist.
## Headless safe: no UI, no input.

signal settings_changed(bot_type: String, settings: Dictionary)

@export var move_speed: float = 6.0
@export var avoidance_enabled: bool = true
@export var avoidance_radius: float = 0.6
@export_range(0.0, 1.0) var path_smoothing: float = 0.35
## Per type overrides, for example {"rifle": {"move_speed": 5.5}, "scout": {"move_speed": 7.0}}.
@export var type_overrides: Dictionary = {}


func _ready() -> void:
	add_to_group("bot_pathfinding_tuner")


func settings_for(bot_type: String = "") -> Dictionary:
	var s := {
		"move_speed": move_speed,
		"avoidance_enabled": avoidance_enabled,
		"avoidance_radius": avoidance_radius,
		"path_smoothing": clampf(path_smoothing, 0.0, 1.0),
	}
	var o: Dictionary = type_overrides.get(bot_type, {})
	for k in o.keys():
		if s.has(k):
			s[k] = o[k]
	return s


func set_override(bot_type: String, key: String, value) -> void:
	var o: Dictionary = type_overrides.get(bot_type, {})
	o[key] = value
	type_overrides[bot_type] = o
	settings_changed.emit(bot_type, settings_for(bot_type))
	apply_all()


## Pushes the settings to every bot in "bot_pathfinding". Returns how many bots were updated.
func apply_all() -> int:
	if not is_inside_tree():
		return 0
	var n := 0
	for bot in get_tree().get_nodes_in_group("bot_pathfinding"):
		apply_to(bot, type_of(bot))
		n += 1
	return n


static func type_of(bot: Node) -> String:
	for g in bot.get_groups():
		var s := String(g)
		if s.begins_with("bot_type_"):
			return s.trim_prefix("bot_type_")
	return ""


func apply_to(bot: Node, bot_type: String) -> void:
	var s := settings_for(bot_type)
	if bot.has_method("apply_pathfinding"):
		bot.call("apply_pathfinding", s)
		return
	for k in s.keys():
		if k in bot:
			bot.set(k, s[k])
