extends Node

var _voices: Array[AudioStreamPlayer] = []
var _sounds: Array[AudioStreamWAV] = []
var _next: int = 0
var _elapsed: float = 0.0

func _ready() -> void:
	add_to_group("hit_feedback_sfx")
	if DisplayServer.get_name() == "headless":
		set_process(false)
		return
	for kind in range(4):
		_sounds.append(_make_sound(kind))
	for index in range(4):
		var voice := AudioStreamPlayer.new()
		if AudioServer.get_bus_index("SFX") >= 0:
			voice.bus = "SFX"
		add_child(voice)
		_voices.append(voice)
	_scan()

func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 1.0:
		_elapsed = 0.0
		_scan()

func _scan() -> void:
	for node in get_tree().get_nodes_in_group("game_events"):
		_connect_signal(node, "shot_hit", _on_hit)
		_connect_signal(node, "kill", _on_kill)
	for node in get_tree().get_nodes_in_group("player"):
		for info in node.get_signal_list():
			if info["name"] == "damage_taken":
				_connect_signal(node, "damage_taken", play_hurt.unbind(info["args"].size()))

func _connect_signal(node: Node, event: String, callback: Callable) -> void:
	if node.has_signal(event) and not node.is_connected(event, callback):
		node.connect(event, callback)

func _is_player(actor) -> bool:
	return actor == null or (is_instance_valid(actor) and actor is Node and actor.is_in_group("player"))

func _on_hit(shooter, _target, headshot: bool) -> void:
	if _is_player(shooter):
		play_hit(headshot)

func _on_kill(killer, _victim, _headshot: bool = false) -> void:
	if _is_player(killer):
		play_kill()

func play_hit(headshot: bool) -> void:
	_play(1 if headshot else 0)

func play_kill() -> void:
	_play(2)

func play_hurt() -> void:
	_play(3)

func _play(kind: int) -> void:
	if _voices.is_empty() or _sounds.is_empty():
		return
	var voice: AudioStreamPlayer = _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stop()
	voice.stream = _sounds[kind]
	voice.play()

func _make_sound(kind: int) -> AudioStreamWAV:
	var duration: float = [0.020, 0.180, 0.120, 0.150][kind]
	var rate: int = 44100
	var count: int = int(duration * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	for index in range(count):
		var t: float = float(index) / rate
		var envelope: float = minf(t / 0.001, 1.0) * (1.0 - t / duration)
		var sample: float = 0.0
		match kind:
			0:
				sample = sin(TAU * 2200.0 * t) * exp(-t * 160.0)
			1:
				sample = (sin(TAU * 3400.0 * t) + 0.25 * sin(TAU * 6800.0 * t)) * exp(-t * 18.0)
			2:
				var beat: float = fmod(t, 0.060)
				var frequency: float = 1600.0 if t < 0.060 else 2400.0
				envelope = minf(beat / 0.002, 1.0) * (1.0 - beat / 0.060)
				sample = sin(TAU * frequency * beat)
			3:
				sample = 0.7 * sin(TAU * 95.0 * t) * exp(-t * 30.0)
				sample += 0.3 * sin(TAU * (400.0 * t + 3300.0 * t * t))
		data.encode_s16(index * 2, int(clampf(sample * envelope * 0.4, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	return stream
