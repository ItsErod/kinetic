## Autoload or any node: call WeaponMaterial.make(part, wear) to get a StandardMaterial3D.
extends RefCounted


static func make(part: String, wear: float = 0.25) -> Material:
	var mat := StandardMaterial3D.new()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.specular_energy = 0.5
	match part:
		"metal":
			mat.albedo_color = Color(0.22, 0.23, 0.24)
			mat.metallic = 0.75
			mat.roughness = 0.42
			mat.rim_enabled = true
			mat.rim = 0.25
			mat.rim_tint = 0.5
		"polymer":
			mat.albedo_color = Color(0.20, 0.21, 0.22)
			mat.metallic = 0.0
			mat.roughness = 0.55
			mat.clearcoat_enabled = true
			mat.clearcoat = 0.1
		"anodized":
			mat.albedo_color = Color(0.22, 0.23, 0.24)
			mat.metallic = 0.75
			mat.roughness = 0.42
			mat.rim_enabled = true
			mat.rim = 0.25
			mat.rim_tint = 0.5
		"glass":
			mat.albedo_color = Color(0.1, 0.15, 0.2, 0.35)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.roughness = 0.05
			mat.metallic = 0.0
		"emissive_dot":
			mat.albedo_color = Color(1.0, 0.25, 0.2)
			mat.emission_enabled = true
			mat.emission_energy_multiplier = 6.0
			mat.emission = Color(1.0, 0.25, 0.2)
		_:
			mat.albedo_color = Color(0.22, 0.23, 0.24)
			mat.metallic = 0.75
			mat.roughness = 0.42
			mat.rim_enabled = true
			mat.rim = 0.25
			mat.rim_tint = 0.5
	_apply_wear(mat, wear)
	return mat


static func make_team_dot(team: String) -> Material:
	var mat := StandardMaterial3D.new()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mat.specular_energy = 0.5
	mat.albedo_color = Color(1.0, 0.25, 0.2)
	mat.emission_enabled = true
	mat.emission_energy_multiplier = 6.0
	mat.emission = Color(1.0, 0.25, 0.2)
	if team == "blue":
		mat.albedo_color = Color(0.25, 0.55, 1.0)
		mat.emission = Color(0.25, 0.55, 1.0)
	return mat


static func _apply_wear(mat: StandardMaterial3D, wear: float) -> void:
	if wear <= 0.0:
		return
	var tex := NoiseTexture2D.new()
	tex.noise = FastNoiseLite.new()
	tex.noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	tex.noise.frequency = 0.02
	tex.noise.seamless = true
	tex.width = 256
	tex.height = 256
	tex.update()
	mat.roughness_texture = tex
	mat.roughness = 0.35 + wear * 0.4
	mat.albedo_color = mat.albedo_color.lerp(Color(0.35, 0.33, 0.3), wear * 0.35)
