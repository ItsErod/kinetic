## Child of root; group "reverb_zones". Switches SFX bus reverb by player zone.

extends Node

var _reverb: AudioEffectReverb
var _bus_index: int = -1
var _current: String = "outdoor"
var _tween: Tween

const PRESETS := {
	"outdoor": {"room_size": 0.2, "damp": 0.7, "wet": 0.08},
	"hangar": {"room_size": 0.8, "damp": 0.35, "wet": 0.3},
	"corridor": {"room_size": 0.45, "damp": 0.5, "wet": 0.22},
}


func _ready() -> void:
	add_to_group("reverb_zones")
	_bus_index = AudioServer.get_bus_index("SFX")
	if _bus_index < 0:
		return
	for i in AudioServer.get_bus_effect_count(_bus_index):
		var fx = AudioServer.get_bus_effect(_bus_index, i)
		if fx is AudioEffectReverb:
			_reverb = fx
			return
	_reverb = AudioEffectReverb.new()
	AudioServer.add_bus_effect(_bus_index, _reverb)
	AudioServer.set_bus_effect_enabled(_bus_index, AudioServer.get_bus_effect_count(_bus_index) - 1, true)
	_apply("outdoor", 0.0)


func _physics_process(_delta: float) -> void:
	if _revert():
		return
	var player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var zone := "outdoor"
	for zn in get_tree().get_nodes_in_group("reverb_zone"):
		if not (zn is Area3D):
			continue
		if not zn.overlaps_body(player):
			continue
		if zn.get_meta("zone", "") != "":
			zone = str(zn.get_meta("zone"))
			break
	if zone != _current:
		set_zone(zone, 0.4)


func set_zone(name: String, blend_time: float = 0.4) -> void:
	if not PRESETS.has(name):
		name = "outdoor"
	_current = name
	_apply(name, blend_time)


func get_zone() -> String:
	return _current


func _apply(name: String, blend_time: float) -> void:
	if _reverb == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var p: Dictionary = PRESETS[name]
	if blend_time <= 0.0:
		_reverb.room_size = p["room_size"]
		_reverb.damp = p["damp"]
		_reverb.wet = p["wet"]
		return
	_tween = create_tween()
	_tween.tween_property(_reverb, "room_size", p["room_size"], blend_time)
	_tween.tween_property(_reverb, "damp", p["damp"], blend_time)
	_tween.tween_property(_reverb, "wet", p["wet"], blend_time)


func _revert() -> bool:
	if _reverb == null:
		return false
	if _tween != null and _tween.is_valid():
		return false
	if _current == "outdoor":
		return false
	_current = "outdoor"
	_apply("outdoor", 0.4)
	return true
