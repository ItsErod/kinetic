## practical light flicker for worn fluorescent tubes and work lights, scans group practical_lights.
class_name PracticalFlickerManager
extends Node

signal blackout_started
signal blackout_ended

enum Profile { STEADY, BUZZ, FAULTY, DYING }

const PRACTICAL_GROUP := "practical_lights"
const SCAN_INTERVAL := 1.0

var _lights: Array = []
var _profiles: Dictionary = {}
var _base_energy: Dictionary = {}
var _global_scale: float = 1.0
var _blackout_until: float = -1.0
var _scan_timer: float = 0.0
var _noise: FastNoiseLite

func _ready() -> void:
	add_to_group("practical_flicker")
	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 0.8
	_scan()

func _process(delta: float) -> void:
	_scan_timer += delta
	if _scan_timer >= SCAN_INTERVAL:
		_scan_timer = 0.0
		_scan()
	var in_blackout := Time.get_ticks_msec() / 1000.0 < _blackout_until
	for light in _lights:
		if not is_instance_valid(light):
			continue
		if not light is OmniLight3D and not light is SpotLight3D:
			continue
		var practical := light as Light3D
		var base: float = _base_energy.get(light, 1.0)
		var profile: int = _profiles.get(light, Profile.STEADY)
		var energy: float = _compute_energy(light, base, profile)
		if in_blackout:
			energy = 0.0
		practical.light_energy = clampf(energy * _global_scale, 0.0, base)

func _scan() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null or not tree.has_method("get_nodes_in_group"):
		return
	var seen: Dictionary = {}
	for node in tree.get_nodes_in_group(PRACTICAL_GROUP):
		if not is_instance_valid(node):
			continue
		if node is OmniLight3D or node is SpotLight3D:
			var practical := node as Light3D
			seen[node] = true
			if not _base_energy.has(node):
				_base_energy[node] = maxf(0.0, practical.light_energy)
			if not _profiles.has(node):
				_profiles[node] = _pick_profile(node)
	for light in _lights:
		if not is_instance_valid(light) or not seen.has(light):
			_base_energy.erase(light)
			_profiles.erase(light)
	_lights = seen.keys()

func _pick_profile(light: Node) -> int:
	if not is_instance_valid(light):
		return Profile.STEADY
	if light.has_method("get_meta") and light.has_meta("flicker"):
		var meta: Variant = light.get_meta("flicker")
		if meta is int:
			return meta
		if meta is String:
			match meta.to_upper():
				"STEADY": return Profile.STEADY
				"BUZZ": return Profile.BUZZ
				"FAULTY": return Profile.FAULTY
				"DYING": return Profile.DYING
	var roll := randf()
	if roll < 0.5:
		return Profile.STEADY
	elif roll < 0.75:
		return Profile.BUZZ
	elif roll < 0.9:
		return Profile.FAULTY
	else:
		return Profile.DYING

func _compute_energy(light: Node, base: float, profile: int) -> float:
	if not is_instance_valid(light):
		return 0.0
	if _noise == null or not _noise.has_method("get_noise_2d"):
		return base
	var t := Time.get_ticks_msec() / 1000.0
	var seed_val := light.get_instance_id() % 1000
	# Sample a line through the simplex field for time-based variation.
	var n := _noise.get_noise_2d(t + seed_val, 0.0)
	match profile:
		Profile.STEADY:
			return base * (1.0 + n * 0.02)
		Profile.BUZZ:
			var buzz := sin(t * 40.0 + seed_val) * 0.05
			return base * (1.0 + n * 0.05 + buzz)
		Profile.FAULTY:
			var dropout := randf() < 0.02
			if dropout:
				return base * 0.1
			return base * (1.0 + n * 0.15)
		Profile.DYING:
			var decay := 1.0 - fmod(t, 10.0) / 10.0
			return base * maxf(0.2, decay) * (1.0 + n * 0.1)
	return base

func set_global_scale(v: float) -> void:
	_global_scale = v

func blackout(duration: float) -> void:
	_blackout_until = Time.get_ticks_msec() / 1000.0 + duration
	blackout_started.emit()

func restore() -> void:
	_blackout_until = -1.0
	blackout_ended.emit()
