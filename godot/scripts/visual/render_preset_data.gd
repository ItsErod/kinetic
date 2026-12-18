## This script defines configuration presets for different rendering settings.
extends RefCounted

## List of available preset names.
const NAMES := ["max4k", "competitive"]

## Dictionary holding configuration presets for various settings.
static var PRESETS: Dictionary = {
	"max4k": {
		"res_w": 3840,
		"res_h": 2160,
		"scaling": "native",
		"scale": 1.0,
		"msaa": 2,
		"taa": true,
		"fsr2": false,
		"mipmap_bias": 0.0,
		"sdfgi": true,
		"sdfgi_cascades": 4,
		"sdfgi_min_cell": 0.25,
		"sdfgi_y_scale": 0.75,
		"sdfgi_max_distance": 128.0,
		"ssao": true,
		"ssao_quality": 3,
		"ssao_half": false,
		"ssil": true,
		"ssil_quality": 2,
		"ssr": true,
		"ssr_steps": 128,
		"fog": true,
		"fog_density": 0.018,
		"fog_length": 90.0,
		"fog_volume_w": 128,
		"fog_volume_d": 96,
		"dir_shadow": 4096,
		"pos_shadow": 4096,
		"shadow_filter": 4,
		"max_shadow_lights": 12,
		"max_lights": 96,
		"max_decals": 96,
		"light_fade_begin": 40.0,
		"light_fade_len": 25.0,
		"lod_threshold": 1.0,
		"glow_levels": [0.0, 0.5, 1.0, 0.8, 0.5, 0.2, 0.0],
		"glow_intensity": 0.5,
		"grain": 0.035,
		"vignette": 0.25,
		"dof_ads": true,
		"auto_exposure": true,
		"exposure_multiplier": 1.1,
		"target_fps_min": 60,
		"target_fps_max": 120
	},
	"competitive": {
		"res_w": 2560,
		"res_h": 1440,
		"scaling": "native",
		"scale": 1.0,
		"msaa": 0,
		"taa": false,
		"fsr2": false,
		"mipmap_bias": 0.0,
		"sdfgi": true,
		"sdfgi_cascades": 3,
		"sdfgi_min_cell": 0.40,
		"sdfgi_y_scale": 0,
		"sdfgi_max_distance": 102.4,
		"ssao": true,
		"ssao_quality": 1,
		"ssao_half": true,
		"ssil": false,
		"ssil_quality": 0,
		"ssr": true,
		"ssr_steps": 48,
		"fog": true,
		"fog_density": 0.014,
		"fog_length": 64.0,
		"fog_volume_w": 64,
		"fog_volume_d": 48,
		"dir_shadow": 2048,
		"pos_shadow": 2048,
		"shadow_filter": 1,
		"max_shadow_lights": 6,
		"max_lights": 48,
		"max_decals": 48,
		"light_fade_begin": 28.0,
		"light_fade_len": 16.0,
		"lod_threshold": 2.0,
		"glow_levels": [0.0, 0.0, 1.0, 0.8, 0.0, 0.0, 0.0],
		"glow_intensity": 0.4,
		"grain": 0.02,
		"vignette": 0.25,
		"dof_ads": false,
		"auto_exposure": false,
		"exposure_multiplier": 1.0,
		"target_fps_min": 240,
		"target_fps_max": 240
	}
}

## Retrieves a duplicate of the specified preset configuration.
static func get_preset(name: String) -> Dictionary:
	if name in PRESETS:
		return PRESETS[name].duplicate()
	else:
		return {}

## Returns a duplicate list of available preset names.
static func names() -> Array:
	return NAMES.duplicate()

## Checks if a given preset name exists.
static func has_preset(name: String) -> bool:
	return name in PRESETS

## Creates an FSR variant of the specified preset.
static func fsr_variant(name: String) -> Dictionary:
	var preset = get_preset(name)
	preset["scaling"] = "fsr2"
	preset["scale"] = 0.667
	preset["fsr2"] = true
	preset["taa"] = false
	preset["msaa"] = 0
	preset["mipmap_bias"] = -0.585
	return preset

## Validates a dictionary against required keys and constraints.
static func validate(d: Dictionary) -> Array:
	var problems: Array = []
	
	var required_keys := [
		"res_w", "res_h", "scaling", "scale", "msaa", "taa", "fsr2", "mipmap_bias",
		"sdfgi", "sdfgi_cascades", "sdfgi_min_cell", "sdfgi_y_scale", "sdfgi_max_distance",
		"ssao", "ssao_quality", "ssao_half", "ssil", "ssil_quality", "ssr", "ssr_steps",
		"fog", "fog_density", "fog_length", "fog_volume_w", "fog_volume_d", "dir_shadow",
		"pos_shadow", "shadow_filter", "max_shadow_lights", "max_lights", "max_decals",
		"light_fade_begin", "light_fade_len", "lod_threshold", "glow_levels", "glow_intensity",
		"grain", "vignette", "dof_ads", "auto_exposure", "exposure_multiplier", "target_fps_min", "target_fps_max"
	]
	
	for key in required_keys:
		if key not in d:
			problems.append("Missing key: " + key)
	
	if d["scale"] < 0.3 or d["scale"] > 1.0:
		problems.append("Scale must be between 0.3 and 1.0")
	
	var shadow_sizes = ["dir_shadow", "pos_shadow"]
	for size_key in shadow_sizes:
		var size = d[size_key]
		if (size & (size - 1)) != 0:
			problems.append(size_key + " must be a power of two")
	
	if d["max_shadow_lights"] > d["max_lights"]:
		problems.append("max_shadow_lights cannot be greater than max_lights")
	
	return problems
