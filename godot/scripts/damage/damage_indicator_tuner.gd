extends Node
## KINETIC damage indicator tuner (G964). Holds the look of damage indicators per damage type (colour, size, time)
## and pushes changes to indicator nodes. Indicators join the group "damage_indicator" and either have a method
## apply_indicator_style(damage_type: String, style: Dictionary) or the properties type_colors, font_size and
## display_duration (scripts/visuals/player_damage_indicator.gd has those). Colours stay grounded: no neon, the red
## and blue team light is the only saturated colour in the game. Headless safe: no UI, no input.

signal indicator_changed(damage_type: String, style: Dictionary)

const DAMAGE_TYPES := ["bullet", "explosive", "fall", "melee"]

@export var size: int = 28
@export var duration: float = 1.2
@export var colors: Dictionary = {
	"bullet": Color(0.92, 0.9, 0.86),
	"explosive": Color(0.95, 0.62, 0.25),
	"fall": Color(0.7, 0.72, 0.75),
	"melee": Color(0.85, 0.8, 0.7),
}
@export var min_size: int = 12
@export var max_size: int = 72


func _ready() -> void:
	add_to_group("damage_indicator_tuner")


func style_for(damage_type: String) -> Dictionary:
	return {"color": colors.get(damage_type, Color(0.92, 0.9, 0.86)), "size": size, "duration": duration}


func set_color(damage_type: String, c: Color) -> void:
	colors[damage_type] = c
	_changed(damage_type)


func set_size(new_size: int) -> void:
	size = clampi(new_size, min_size, max_size)
	for t in DAMAGE_TYPES:
		_changed(t)


func set_duration(seconds: float) -> void:
	duration = maxf(seconds, 0.05)
	for t in DAMAGE_TYPES:
		_changed(t)


func _changed(damage_type: String) -> void:
	indicator_changed.emit(damage_type, style_for(damage_type))
	apply_all()


## Pushes every type's style to every node in "damage_indicator". Returns how many nodes were updated.
func apply_all() -> int:
	if not is_inside_tree():
		return 0
	var n := 0
	for node in get_tree().get_nodes_in_group("damage_indicator"):
		apply_to(node)
		n += 1
	return n


func apply_to(node: Node) -> void:
	if node.has_method("apply_indicator_style"):
		for t in colors.keys():
			node.call("apply_indicator_style", t, style_for(t))
		return
	if "type_colors" in node:
		node.set("type_colors", colors.duplicate())
	if "font_size" in node:
		node.set("font_size", size)
	if "display_duration" in node:
		node.set("display_duration", duration)
