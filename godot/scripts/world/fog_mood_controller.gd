## Autoload or scene child in group "fog_mood"; tweens the existing WorldEnvironment fog and glow.
extends Node

const PRESETS: Dictionary = {
	"dusk": {
		"density": 0.035,
		"color": Color(0.35, 0.22, 0.5),
		"glow": 0.9,
	},
	"storm": {
		"density": 0.05,
		"color": Color(0.2, 0.25, 0.35),
		"glow": 0.0,
	},
	"night": {
		"density": 0.028,
		"color": Color(0.08, 0.1, 0.2),
		"glow": 1.1,
	},
	"clear": {
		"density": 0.015,
		"color": Color(0.5, 0.4, 0.55),
		"glow": 0.0,
	},
}

var _mood: String = "dusk"
var _tween: Tween = null


func _ready() -> void:
	add_to_group("fog_mood")


func set_mood(name: String, seconds: float = 2.0) -> void:
	if not PRESETS.has(name):
		return
	var env: Environment = _find_environment()
	if env == null:
		return
	var preset: Dictionary = PRESETS[name]
	_mood = name
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_SINE)
	_tween.set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(env, "volumetric_fog_density", float(preset["density"]), seconds)
	_tween.tween_property(env, "volumetric_fog_albedo", Color(preset["color"]), seconds)
	_tween.tween_property(env, "glow_intensity", float(preset["glow"]), seconds)


func get_mood() -> String:
	return _mood


func list_moods() -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for key in PRESETS:
		out.append(String(key))
	return out


func _find_environment() -> Environment:
	var node: Node = get_tree().get_first_node_in_group("world_environment")
	if node != null and node is WorldEnvironment:
		var we: WorldEnvironment = node as WorldEnvironment
		if we.environment != null:
			return we.environment
	var nodes: Array = get_tree().get_nodes_in_group("world_environment")
	for n in nodes:
		if n is WorldEnvironment:
			var we2: WorldEnvironment = n as WorldEnvironment
			if we2.environment != null:
				return we2.environment
	var all: Array = get_tree().get_nodes_in_group("world")
	for n in all:
		if n is WorldEnvironment:
			var we3: WorldEnvironment = n as WorldEnvironment
			if we3.environment != null:
				return we3.environment
	return null
