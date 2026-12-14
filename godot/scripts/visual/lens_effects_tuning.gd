## Autoload: add as a singleton named "LensTuning" in Project Settings.
extends Node

## Preset key names.
const PRESET_SUBTLE := "subtle"
const PRESET_DRAMATIC := "dramatic"
const PRESET_CINEMATIC := "cinematic"

## Vignette intensity, 0.0 to 1.0.
@export var vignette_intensity: float = 0.35

## Film grain amount, 0.0 to 1.0.
@export var film_grain: float = 0.12

## Chromatic aberration strength, 0.0 to 1.0.
@export var chromatic_aberration: float = 0.08

## Preset lookup table.
var presets: Dictionary = {
	PRESET_SUBTLE: {
		"vignette_intensity": 0.2,
		"film_grain": 0.05,
		"chromatic_aberration": 0.03,
	},
	PRESET_DRAMATIC: {
		"vignette_intensity": 0.6,
		"film_grain": 0.25,
		"chromatic_aberration": 0.18,
	},
	PRESET_CINEMATIC: {
		"vignette_intensity": 0.35,
		"film_grain": 0.12,
		"chromatic_aberration": 0.08,
	},
}


func _ready() -> void:
	add_to_group("lens_tuning")
	apply_preset(PRESET_CINEMATIC)


## Apply a named preset to the exported values.
func apply_preset(preset_name: String) -> void:
	if not presets.has(preset_name):
		push_warning("LensTuning: unknown preset '%s'" % preset_name)
		return
	var p: Dictionary = presets[preset_name]
	if "vignette_intensity" in p:
		vignette_intensity = clampf(float(p["vignette_intensity"]), 0.0, 1.0)
	if "film_grain" in p:
		film_grain = clampf(float(p["film_grain"]), 0.0, 1.0)
	if "chromatic_aberration" in p:
		chromatic_aberration = clampf(float(p["chromatic_aberration"]), 0.0, 1.0)


## Return the current settings as a dictionary.
func get_settings() -> Dictionary:
	return {
		"vignette_intensity": vignette_intensity,
		"film_grain": film_grain,
		"chromatic_aberration": chromatic_aberration,
	}


## List available preset names.
func get_preset_names() -> Array:
	return presets.keys()


## Smoothly interpolate current values toward a target over time.
func lerp_to(target: Dictionary, t: float) -> void:
	if "vignette_intensity" in target:
		vignette_intensity = lerpf(vignette_intensity, clampf(float(target["vignette_intensity"]), 0.0, 1.0), t)
	if "film_grain" in target:
		film_grain = lerpf(film_grain, clampf(float(target["film_grain"]), 0.0, 1.0), t)
	if "chromatic_aberration" in target:
		chromatic_aberration = lerpf(chromatic_aberration, clampf(float(target["chromatic_aberration"]), 0.0, 1.0), t)
