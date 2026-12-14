extends Node

## Input recorder for KINETIC game, records and replays input actions for tests.

@export var actions: Array = ["move_forward", "move_back", "move_left", "move_right", "jump", "crouch", "walk", "fire", "aim", "reload"]

var recording: bool = false
var replaying: bool = false
var recorded_frames: Array = []
var current_replay_frame: int = 0
var _mouse_accum: Vector2 = Vector2.ZERO

func _ready() -> void:
	set_process(true)
	set_physics_process(true)

func start_recording() -> void:
	recording = true
	recorded_frames.clear()
	current_replay_frame = 0

func stop_recording() -> void:
	recording = false

func start_replay(frames: Array = []) -> void:
	if frames.size() > 0:
		recorded_frames = frames
	replaying = true
	current_replay_frame = 0

func stop_replay() -> void:
	replaying = false
	for action in actions:
		if Input.is_action_pressed(action):
			Input.action_release(action)

func is_replaying() -> bool:
	return replaying

func _input(event: InputEvent) -> void:
	if recording and event is InputEventMouseMotion:
		_mouse_accum += (event as InputEventMouseMotion).relative

func _physics_process(_delta: float) -> void:
	if recording:
		var frame_data = {}
		frame_data["actions"] = []
		frame_data["mouse_motion"] = Vector2.ZERO
		
		for action in actions:
			if Input.is_action_pressed(action):
				frame_data["actions"].append(action)
		
		frame_data["mouse_motion"] = _mouse_accum
		_mouse_accum = Vector2.ZERO
			
		recorded_frames.append(frame_data)
	
	if replaying and recorded_frames.size() > 0:
		var current_frame = recorded_frames[current_replay_frame]
		
		for action in actions:
			if action in current_frame["actions"]:
				if not Input.is_action_pressed(action):
					Input.action_press(action)
			else:
				if Input.is_action_pressed(action):
					Input.action_release(action)
		
		current_replay_frame += 1
		if current_replay_frame >= recorded_frames.size():
			stop_replay()

func save_to(path: String) -> bool:
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	
	var json = JSON.stringify(recorded_frames)
	file.store_string(json)
	file.close()
	
	return true

func load_from(path: String) -> bool:
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	
	var json = file.get_as_text()
	file.close()
	
	var parsed = JSON.parse_string(json)
	if not (parsed is Array):
		return false
	recorded_frames = parsed
	
	return true
