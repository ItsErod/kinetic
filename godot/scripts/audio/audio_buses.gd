extends RefCounted

static func ensure() -> void:
	# Create audio buses if they don't exist
	for bus_name in ["Music", "SFX", "UI", "Ambience", "Voice"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus(bus_name)
	
	# Set up effects
	# Ambience Reverb
	if AudioServer.get_bus_effect_count("Ambience") == 0:
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.8
		reverb.wet = 0.35
		AudioServer.set_bus_effect("Ambience", reverb)
	
	# SFX Limiter
	if AudioServer.get_bus_effect_count("SFX") == 0:
		var limiter := AudioEffectLimiter.new()
		limiter.attack_time = 0.001
		limiter.release_time = 0.05
		limiter.threshold_db = -10.0
		AudioServer.set_bus_effect("SFX", limiter)
	
	# Master Limiter
	if AudioServer.get_bus_effect_count("Master") == 0:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.3
		AudioServer.set_bus_effect("Master", limiter)
	
	# Set up sends
	AudioServer.set_bus_send("Music", "Master", 1.0)
	AudioServer.set_bus_send("SFX", "Master", 1.0)
	AudioServer.set_bus_send("UI", "Master", 1.0)
	AudioServer.set_bus_send("Ambience", "Master", 1.0)
	AudioServer.set_bus_send("Voice", "Master", 1.0)

static func set_volume(bus_name: String, linear: float) -> void:
	var volume_db := linear_to_db(linear)
	AudioServer.set_bus_volume_db(bus_name, volume_db)

static func apply_settings() -> void:
	var file := ConfigFile.new()
	if file.load("user://settings.cfg", "settings") == OK:
		var master_volume := file.get_value("settings", "master_volume", 1.0)
		var music_volume := file.get_value("settings", "music_volume", 0.8)
		var sfx_volume := file.get_value("settings", "sfx_volume", 1.0)
		
		set_volume("Master", master_volume)
		set_volume("Music", music_volume)
		set_volume("SFX", sfx_volume)
		
		file.save()
		file.free()
