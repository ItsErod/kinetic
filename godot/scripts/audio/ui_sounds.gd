extends Node
## Generates short UI blips in code with AudioStreamWAV and plays them using AudioStreamPlayer nodes.

@export var ui_bus = "UI"
@export var master_bus = "Master"

const SAMPLE_RATE = 22050
const CHANNELS = 1

var sound_cache: Dictionary[String, AudioStreamWAV] = {}
var audio_players: Array[AudioStreamPlayer] = []



func _ready() -> void:
	add_to_group("ui_sounds")
	if DisplayServer.get_name() == "headless":
		return
	
	# Create audio streams for each sound effect
	sound_cache["hover"] = generate_audio_stream(1200, 40)
	sound_cache["click"] = generate_audio_stream(800, 60)
	sound_cache["confirm"] = generate_confirm_sound()
	sound_cache["back"] = generate_back_sound()
	sound_cache["error"] = generate_error_sound()
	
	# Create a pool of AudioStreamPlayer nodes
	for i in range(4):
		var player := AudioStreamPlayer.new()
		player.stream = null
		add_child(player)
		audio_players.append(player)
	
	# Set the correct bus for the players
	var bus_index = AudioServer.get_bus_index(ui_bus)
	if bus_index != -1:
		for player in audio_players:
			player.bus = ui_bus
	else:
		for player in audio_players:
			player.bus = master_bus

func play(sound_name: String) -> void:
	if not has_sound(sound_name):
		return
	
	var stream = sound_cache[sound_name]
	for player in audio_players:
		if player.playing == false:
			player.stream = stream
			player.play()
			break

func has_sound(n: String) -> bool:
	return n in sound_cache.keys()

func generate_audio_stream(freq: int, duration_ms: int) -> AudioStreamWAV:
	var samples = PackedByteArray()
	var duration_samples = int(duration_ms * SAMPLE_RATE / 1000.0)
	
	for i in range(duration_samples):
		var t = float(i) / SAMPLE_RATE
		var sample_value = sin(t * freq * TAU) * 32767.0
		var s16: int = int(sample_value) & 0xFFFF
		samples.append(s16 & 0xFF)
		samples.append(s16 >> 8)
	
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = CHANNELS == 2
	wav.data = samples
	
	return wav

func generate_confirm_sound() -> AudioStreamWAV:
	var samples = PackedByteArray()
	var duration_samples = int(140 * SAMPLE_RATE / 1000.0)
	
	for i in range(duration_samples):
		var t = float(i) / SAMPLE_RATE
		var freq = lerp(600, 900, min(t * 2.0, 1.0))
		var sample_value = sin(t * freq * TAU) * 32767.0
		var s16: int = int(sample_value) & 0xFFFF
		samples.append(s16 & 0xFF)
		samples.append(s16 >> 8)
	
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = CHANNELS == 2
	wav.data = samples
	
	return wav

func generate_back_sound() -> AudioStreamWAV:
	var samples = PackedByteArray()
	var duration_samples = int(120 * SAMPLE_RATE / 1000.0)
	
	for i in range(duration_samples):
		var t = float(i) / SAMPLE_RATE
		var freq = lerp(1200, 800, min(t * 2.0, 1.0))
		var sample_value = sin(t * freq * TAU) * 32767.0
		var s16: int = int(sample_value) & 0xFFFF
		samples.append(s16 & 0xFF)
		samples.append(s16 >> 8)
	
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = CHANNELS == 2
	wav.data = samples
	
	return wav

func generate_error_sound() -> AudioStreamWAV:
	var samples = PackedByteArray()
	var duration_samples = int(180 * SAMPLE_RATE / 1000.0)
	
	for i in range(duration_samples):
		var t = float(i) / SAMPLE_RATE
		var pulse_width = 0.05
		var square_wave = 1.0 if fmod(t, pulse_width * 2.0) < pulse_width else -1.0
		var sample_value = square_wave * 32767.0
		var s16: int = int(sample_value) & 0xFFFF
		samples.append(s16 & 0xFF)
		samples.append(s16 >> 8)
	
	var wav = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = CHANNELS == 2
	wav.data = samples
	
	return wav
