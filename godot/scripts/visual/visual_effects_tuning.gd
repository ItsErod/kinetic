## Autoload: VisualEffectsTuning (singleton for visual effect parameters)
extends Node

signal visual_effects_updated(effect_name: String, value: float)
signal all_effects_reset()

@export var vignette_intensity: float = 0.5:
	set(v):
		vignette_intensity = clampf(v, 0.0, 1.0)
		visual_effects_updated.emit("vignette_intensity", vignette_intensity)

@export var chromatic_aberration: float = 0.1:
	set(v):
		chromatic_aberration = clampf(v, 0.0, 1.0)
		visual_effects_updated.emit("chromatic_aberration", chromatic_aberration)

@export var light_shaft_intensity: float = 0.3:
	set(v):
		light_shaft_intensity = clampf(v, 0.0, 1.0)
		visual_effects_updated.emit("light_shaft_intensity", light_shaft_intensity)

@export var particle_density: float = 1.0:
	set(v):
		particle_density = clampf(v, 0.0, 5.0)
		visual_effects_updated.emit("particle_density", particle_density)

@export var bloom_strength: float = 0.4:
	set(v):
		bloom_strength = clampf(v, 0.0, 1.0)
		visual_effects_updated.emit("bloom_strength", bloom_strength)

@export var motion_blur: float = 0.2:
	set(v):
		motion_blur = clampf(v, 0.0, 1.0)
		visual_effects_updated.emit("motion_blur", motion_blur)

@export var fog_density: float = 0.05:
	set(v):
		fog_density = clampf(v, 0.0, 1.0)
		visual_effects_updated.emit("fog_density", fog_density)

@export var ambient_occlusion: float = 0.3:
	set(v):
		ambient_occlusion = clampf(v, 0.0, 1.0)
		visual_effects_updated.emit("ambient_occlusion", ambient_occlusion)

func _ready() -> void:
	add_to_group("visual_effects_tuning")

func get_all_effects() -> Dictionary:
	return {
		"vignette_intensity": vignette_intensity,
		"chromatic_aberration": chromatic_aberration,
		"light_shaft_intensity": light_shaft_intensity,
		"particle_density": particle_density,
		"bloom_strength": bloom_strength,
		"motion_blur": motion_blur,
		"fog_density": fog_density,
		"ambient_occlusion": ambient_occlusion,
	}

func set_effect(effect_name: String, value: float) -> void:
	match effect_name:
		"vignette_intensity":
			vignette_intensity = value
		"chromatic_aberration":
			chromatic_aberration = value
		"light_shaft_intensity":
			light_shaft_intensity = value
		"particle_density":
			particle_density = value
		"bloom_strength":
			bloom_strength = value
		"motion_blur":
			motion_blur = value
		"fog_density":
			fog_density = value
		"ambient_occlusion":
			ambient_occlusion = value
		_:
			push_warning("Unknown visual effect: " + effect_name)

func reset_all_effects() -> void:
	vignette_intensity = 0.5
	chromatic_aberration = 0.1
	light_shaft_intensity = 0.3
	particle_density = 1.0
	bloom_strength = 0.4
	motion_blur = 0.2
	fog_density = 0.05
	ambient_occlusion = 0.3
	all_effects_reset.emit()

func apply_preset(preset_name: String) -> void:
	match preset_name:
		"cinematic":
			vignette_intensity = 0.7
			chromatic_aberration = 0.2
			bloom_strength = 0.6
			motion_blur = 0.4
			light_shaft_intensity = 0.5
			fog_density = 0.1
		"combat":
			vignette_intensity = 0.3
			chromatic_aberration = 0.05
			bloom_strength = 0.2
			motion_blur = 0.5
			light_shaft_intensity = 0.2
			fog_density = 0.02
		"exploration":
			vignette_intensity = 0.4
			chromatic_aberration = 0.1
			bloom_strength = 0.3
			motion_blur = 0.1
			light_shaft_intensity = 0.6
			fog_density = 0.08
		"minimal":
			vignette_intensity = 0.0
			chromatic_aberration = 0.0
			bloom_strength = 0.0
			motion_blur = 0.0
			light_shaft_intensity = 0.0
			fog_density = 0.0
		_:
			push_warning("Unknown preset: " + preset_name)
