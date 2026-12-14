## Child of a Node3D; call static funcs to build soldier materials.
extends RefCounted


static func make(kind: String, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	match kind:
		"armor_plate":
			m.albedo_color = Color(0.45, 0.45, 0.47) * tint
			m.metallic = 0.2
			m.roughness = 0.5
			m.normal_enabled = true
			m.normal_scale = 0.3
		"fabric":
			m.albedo_color = Color(0.12, 0.12, 0.14) * tint
			m.roughness = 0.9
			m.normal_enabled = true
			m.normal_scale = 1.0
			m.rim_enabled = true
			m.rim = 0.2
		"rubber":
			m.albedo_color = Color(0.1, 0.1, 0.1) * tint
			m.roughness = 0.85
		"visor":
			m.albedo_color = Color(0.05, 0.06, 0.08) * tint
			m.roughness = 0.05
			m.metallic = 0.0
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.85
		"skin_hand":
			m.albedo_color = Color(0.8, 0.62, 0.5) * tint
			m.roughness = 0.55
			m.subsurface_scattering_enabled = true
			m.subsurface_scattering_strength = 0.3
		_:
			m.albedo_color = tint
	return m


static func team_strip(team: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.emission_enabled = true
	m.emission_energy_multiplier = 2.0
	if team == "blue":
		m.emission = Color(0.25, 0.55, 1.0)
	else:
		m.emission = Color(1.0, 0.25, 0.2)
	m.albedo_color = Color(0.05, 0.05, 0.05)
	m.roughness = 0.4
	return m
