## Autoload or any node: call EmissiveMaterials.practical("red") / .panel(color) and add EmissiveFlicker as a child.
class_name EmissiveMaterials
extends RefCounted


static func practical(team_or_color: Variant, energy: float = 1.5) -> StandardMaterial3D:
	var c := _color_from(team_or_color)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = clamp(energy, 0.0, 2.0)
	m.albedo_color = c.darkened(0.4)
	m.roughness = 0.6
	return m


static func panel(color: Color, energy: float = 3.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.albedo_color = color
	m.roughness = 0.7
	m.metallic = 0.0
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


static func _color_from(v: Variant) -> Color:
	if v is Color:
		return v
	if v is String:
		var s := (v as String).to_lower()
		if s == "red":
			return Color("#ff2a3a")
		if s == "blue":
			return Color("#2a7bff")
		if s == "white" or s == "practical":
			return Color(0.92, 0.95, 1.0)
		if s == "warm":
			return Color(1.0, 0.86, 0.66)
	return Color(0.92, 0.95, 1.0)


class EmissiveFlicker:
	extends Node

	var mat: StandardMaterial3D = null
	var base_energy: float = 5.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var _flickering: bool = false
	var _dip_until: float = 0.0
	var _next_dip: float = 0.0
	var _dip_energy: float = 0.0


	func _init(material: StandardMaterial3D, seed: int = -1) -> void:
		mat = material
		if seed >= 0:
			rng.seed = seed
		else:
			rng.randomize()
		if mat != null:
			base_energy = mat.emission_energy_multiplier
		_next_dip = Time.get_ticks_msec() / 1000.0 + rng.randf_range(4.0, 15.0)
		set_process(false)


	func _process(delta: float) -> void:
		if mat == null or not is_instance_valid(mat):
			mat = null
			set_process(false)
			return
		var t := Time.get_ticks_msec() / 1000.0
		if _flickering:
			if t >= _dip_until:
				mat.emission_energy_multiplier = base_energy
				_flickering = false
				_next_dip = t + rng.randf_range(4.0, 15.0)
				set_process(false)
			return
		if t >= _next_dip:
			_flickering = true
			_dip_until = t + rng.randf_range(0.04, 0.15)
			_dip_energy = base_energy * 0.15
			mat.emission_energy_multiplier = _dip_energy
			set_process(true)


	func set_flicker_enabled(enabled: bool) -> void:
		if not enabled:
			if mat != null and is_instance_valid(mat):
				mat.emission_energy_multiplier = base_energy
			_flickering = false
			set_process(false)
		else:
			_next_dip = Time.get_ticks_msec() / 1000.0 + rng.randf_range(0.0, 0.5)
			set_process(true)
