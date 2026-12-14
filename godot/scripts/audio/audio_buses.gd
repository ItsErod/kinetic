extends RefCounted

static func ensure() -> void:
	# Create audio buses if they don't exist
	for bus_name in ["Music", "SFX", "UI", "Ambience", "Voice"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)

	# Set up effects
	# Ambience Reverb
	var amb_idx := AudioServer.get_bus_index("Ambience")
	if amb_idx != -1 and AudioServer.get_bus_effect_count(amb_idx) == 0:
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.8
		reverb.wet = 0.35
		AudioServer.add_bus_effect(amb_idx, reverb)

	# SFX Limiter
	var sfx_idx := AudioServer.get_bus_index("SFX")
	if sfx_idx != -1 and AudioServer.get_bus_effect_count(sfx_idx) == 0:
		var limiter := AudioEffectLimiter.new()
		limiter.threshold_db = -10.0
		AudioServer.add_bus_effect(sfx_idx, limiter)

	# Master Limiter
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx != -1 and AudioServer.get_bus_effect_count(master_idx) == 0:
		var hard_limiter := AudioEffectHardLimiter.new()
		hard_limiter.ceiling_db = -0.3
		AudioServer.add_bus_effect(master_idx, hard_limiter)

	# Set up sends
	for bus_name in ["Music", "SFX", "UI", "Ambience", "Voice"]:
		var idx := AudioServer.get_bus_index(bus_name)
		if idx != -1:
			AudioServer.set_bus_send(idx, &"Master")

static func set_volume(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_volume_db(idx, linear_to_db(linear))

static func apply_settings() -> void:
	var file := ConfigFile.new()
	if file.load("user://settings.cfg") == OK:
		var master_volume: float = file.get_value("settings", "master_volume", 1.0)
		var music_volume: float = file.get_value("settings", "music_volume", 0.8)
		var sfx_volume: float = file.get_value("settings", "sfx_volume", 1.0)

		set_volume("Master", master_volume)
		set_volume("Music", music_volume)
		set_volume("SFX", sfx_volume)
