extends Node3D

@export var drone_model: PackedScene
@export var speed: float = 50.0

var audio_stream_player: AudioStreamPlayer3D

func _ready() -> void:
	if not InputMap.has_action("move_forward"):
		InputMap.add_action("move_forward")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	if not InputMap.action_has_event("move_forward", ev):
		InputMap.action_add_event("move_forward", ev)

	if not InputMap.has_action("move_back"):
		InputMap.add_action("move_back")
	ev = InputEventKey.new()
	ev.physical_keycode = KEY_S
	if not InputMap.action_has_event("move_back", ev):
		InputMap.action_add_event("move_back", ev)

	if not InputMap.has_action("move_left"):
		InputMap.add_action("move_left")
	ev = InputEventKey.new()
	ev.physical_keycode = KEY_A
	if not InputMap.action_has_event("move_left", ev):
		InputMap.action_add_event("move_left", ev)

	if not InputMap.has_action("move_right"):
		InputMap.add_action("move_right")
	ev = InputEventKey.new()
	ev.physical_keycode = KEY_D
	if not InputMap.action_has_event("move_right", ev):
		InputMap.action_add_event("move_right", ev)

	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
	var mouse_ev := InputEventMouseButton.new()
	mouse_ev.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.action_has_event("fire", mouse_ev):
		InputMap.action_add_event("fire", mouse_ev)

	if not InputMap.has_action("aim"):
		InputMap.add_action("aim")
	mouse_ev = InputEventMouseButton.new()
	mouse_ev.button_index = MOUSE_BUTTON_RIGHT
	if not InputMap.action_has_event("aim", mouse_ev):
		InputMap.action_add_event("aim", mouse_ev)

	if drone_model:
		var drone = drone_model.instantiate() as Node3D
		add_child(drone)

	audio_stream_player = AudioStreamPlayer3D.new()
	add_child(audio_stream_player)
	if FileAccess.file_exists("res://sounds/ambient_drone.wav"):
		var audio_stream = AudioStream.new()
		audio_stream_player.stream = audio_stream
		audio_stream.load("res://sounds/ambient_drone.wav")
	else:
		print("Ambient drone sound not found.")

	add_to_group("drones")

func _process(delta: float) -> void:
	var direction = Vector3.ZERO
	if Input.is_action_pressed("move_forward"):
		direction += transform.basis.z
	if Input.is_action_pressed("move_back"):
		direction -= transform.basis.z
	if Input.is_action_pressed("move_left"):
		direction -= transform.basis.x
	if Input.is_action_pressed("move_right"):
		direction += transform.basis.x

	position += direction.normalized() * speed * delta
