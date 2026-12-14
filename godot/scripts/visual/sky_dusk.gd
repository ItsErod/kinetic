## Child node of the WorldEnvironment (or any Node3D); call SkyDusk.make_sky("dusk") and apply_to(env, kind).
class_name SkyDusk
extends RefCounted


static func make_sky(kind: String = "dusk") -> Sky:
	var sky := Sky.new()
	sky.radiance_size = 256

	if kind == "dusk":
		if ResourceLoader.exists("res://assets/thirdparty/hdri/dusk.hdr"):
			var mat := PanoramaSkyMaterial.new()
			mat.sky = load("res://assets/thirdparty/hdri/dusk.hdr")
			mat.filter = true
			sky.sky_material = mat
			return sky
		var mat := ProceduralSkyMaterial.new()
		mat.sky_top_color = Color(0.16, 0.22, 0.34)
		mat.horizon_color = Color(0.80, 0.52, 0.32)
		mat.sky_curve = 0.12
		mat.ground_color = Color(0.05, 0.045, 0.04)
		mat.ground_curve = 0.08
		mat.sun_curve_max = 30.0
		mat.sun_curve = 0.15
		sky.sky_material = mat
		return sky

	if kind == "overcast":
		var mat := ProceduralSkyMaterial.new()
		mat.sky_top_color = Color(0.30, 0.32, 0.36)
		mat.horizon_color = Color(0.42, 0.44, 0.48)
		mat.sky_curve = 0.25
		mat.ground_color = Color(0.10, 0.10, 0.11)
		mat.ground_curve = 0.15
		mat.sun_curve_max = 10.0
		mat.sun_curve = 0.05
		sky.sky_material = mat
		return sky

	if kind == "night":
		var mat := ProceduralSkyMaterial.new()
		mat.sky_top_color = Color(0.02, 0.03, 0.08)
		mat.horizon_color = Color(0.08, 0.10, 0.18)
		mat.sky_curve = 0.10
		mat.ground_color = Color(0.01, 0.01, 0.02)
		mat.ground_curve = 0.08
		mat.sun_curve_max = 5.0
		mat.sun_curve = 0.02
		sky.sky_material = mat
		return sky

	# Unknown kind falls back to dusk.
	var mat := ProceduralSkyMaterial.new()
	mat.sky_top_color = Color(0.16, 0.22, 0.34)
	mat.horizon_color = Color(0.80, 0.52, 0.32)
	mat.sky_curve = 0.12
	mat.ground_color = Color(0.05, 0.045, 0.04)
	mat.ground_curve = 0.08
	mat.sun_curve_max = 30.0
	mat.sun_curve = 0.15
	sky.sky_material = mat
	return sky


static func apply_to(env: Environment, kind: String) -> void:
	if env == null:
		return
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.sky = make_sky(kind)
