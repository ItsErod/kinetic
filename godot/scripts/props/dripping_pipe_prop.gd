## Autoload this script as DrippingPipeProp

extends StaticBody3D

@export var drip_sound: AudioStream
@export var mesh_resource: PackedScene

@onready var mesh_instance: MeshInstance3D = $MeshInstance3D
@onready var animation_player: AnimationPlayer = $AnimationPlayer

func _ready():
	if mesh_resource.is_valid():
		var pipe_instance = mesh_resource.instantiate() as MeshInstance3D
		add_child(pipe_instance)
	
	if animation_player.has_animation("drip"):
		animation_player.play("drip")
	
	add_to_group("dripping_pipes")

func _on_drip_animation_finished():
	var audio_stream_player = AudioStreamPlayer.new()
	audio_stream_player.stream = drip_sound
	add_child(audio_stream_player)
	audio_stream_player.play()
