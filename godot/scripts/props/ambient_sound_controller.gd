## Ambient sound controller for the hub. Autoloaded.

extends Node

@export var sound_volume: float = 0.5
@export var sound_list: Array[String] = []

var audio_stream_players: Array[AudioStreamPlayer3D]

func _ready() -> void:
	if not has_method("get_nodes_in_group"):
		return

	var hub_audio_nodes = get_tree().get_nodes_in_group("hub_audio")
	if hub_audio_nodes.size() > 0:
		return

	add_to_group("hub_audio")

	audio_stream_players = []

	for sound_path in sound_list:
		var audio_player = AudioStreamPlayer3D.new()
		if FileAccess.file_exists(sound_path):
			var stream = load(sound_path) as AudioStream
			audio_player.stream = stream
			add_child(audio_player)
			audio_stream_players.append(audio_player)
			audio_player.volume_db = linear_to_db(sound_volume)

func _process(delta: float) -> void:
	for audio_player in audio_stream_players:
		if not audio_player.is_playing():
			audio_player.play()
