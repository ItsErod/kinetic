extends Node3D

@export var capture_sound: AudioStream
@export var capture_time: float = 10.0

signal on_capture(player)

var capturing_player: CharacterBody3D = null
var timer: Timer

func _ready() -> void:
	add_to_group("hub_props")
	
	timer = Timer.new()
	timer.wait_time = capture_time
	timer.one_shot = true
	add_child(timer)
	
	# Visual setup (assuming a MeshInstance3D child for simplicity)
	var mesh_instance = $MeshInstance3D
	if mesh_instance != null:
		mesh_instance.material_override.modulate = Color(1.0, 1.0, 1.0, 1.0)
	
	# Connect signals
	timer.timeout.connect(_on_capture_timeout)
	
	# Register input action if needed
	if not InputMap.has_action("capture"):
		InputMap.add_action("capture")

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("capture") and capturing_player == null:
		capturing_player = get_tree().get_first_node_in_group("player")
		if capturing_player != null:
			_start_capture()

func _start_capture() -> void:
	var mesh_instance = $MeshInstance3D
	if mesh_instance != null:
		mesh_instance.material_override.modulate = Color(0.25, 0.55, 1.0, 0.85)  # Blue accent
	
	timer.start()

func _on_capture_timeout() -> void:
	if capturing_player != null:
		on_capture.emit(capturing_player)
		var audio_stream_player = AudioStreamPlayer.new()
		audio_stream_player.stream = capture_sound
		add_child(audio_stream_player)
		audio_stream_player.play()
		
		var mesh_instance = $MeshInstance3D
		if mesh_instance != null:
			mesh_instance.material_override.modulate = Color(1.0, 1.0, 1.0, 1.0)
		
		capturing_player = null
