## Autoload this script as "AmbientOvercast" in the project settings.

extends Node

@onready var ambient_sound: AudioStreamPlayer3D = $AudioStreamPlayer3D
@export var sound_path: String = "res://sounds/overcast_loop.ogg"

func _ready() -> void:
	if FileAccess.file_exists(sound_path):
		var stream = load(sound_path) as AudioStream
		ambient_sound.stream = stream
		ambient_sound.looping = true
		ambient_sound.volume_db = -20.0  # Lower volume for ambient sound
		ambient_sound.play()
	else:
		print("Sound file not found: ", sound_path)

func _on_game_event(event_name: String) -> void:
	if event_name == "overcast_start":
		if not ambient_sound.is_playing():
			ambient_sound.play()
	elif event_name == "overcast_end":
		if ambient_sound.is_playing():
			ambient_sound.stop()
