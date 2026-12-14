extends Node3D

## PlayerMovementInputMapper.gd
## Maps input actions to player movement states such as running, jumping, and sliding.
## Uses exported variables for input action names.

@export var move_forward_action: String = "move_forward"
@export var move_back_action: String = "move_back"
@export var move_left_action: String = "move_left"
@export var move_right_action: String = "move_right"
@export var jump_action: String = "jump"
@export var crouch_action: String = "crouch"

signal movement_state_changed(state: String)

var is_moving_forward: bool = false
var is_moving_backward: bool = false
var is_moving_left: bool = false
var is_moving_right: bool = false
var is_jumping: bool = false
var is_crouching: bool = false

func _ready() -> void:
	# Connect input actions to their respective handlers
	input_map()

func input_map() -> void:
	if InputMap.has_action(move_forward_action):
		Input.action_add_event(move_forward_action, InputEventKey.new().with_physical_keycode(KEY_W))
	if InputMap.has_action(move_back_action):
		Input.action_add_event(move_back_action, InputEventKey.new().with_physical_keycode(KEY_S))
	if InputMap.has_action(move_left_action):
		Input.action_add_event(move_left_action, InputEventKey.new().with_physical_keycode(KEY_A))
	if InputMap.has_action(move_right_action):
		Input.action_add_event(move_right_action, InputEventKey.new().with_physical_keycode(KEY_D))
	if InputMap.has_action(jump_action):
		Input.action_add_event(jump_action, InputEventKey.new().with_physical_keycode(KEY_SPACE))
	if InputMap.has_action(crouch_action):
		Input.action_add_event(crouch_action, InputEventKey.new().with_physical_keycode(KEY_C))

	set_process_input(true)

func _input(event: InputEvent) -> void:
	match event:
		is InputEventAction:
			handle_movement_input(event.action, event.pressed)

func handle_movement_input(action: String, pressed: bool) -> void:
	match action:
		move_forward_action:
			is_moving_forward = pressed
		move_back_action:
			is_moving_backward = pressed
		move_left_action:
			is_moving_left = pressed
		move_right_action:
			is_moving_right = pressed
		jump_action:
			is_jumping = pressed
		crouch_action:
			is_crouching = pressed

	update_movement_state()

func update_movement_state() -> void:
	var state: String = "idle"
	if is_jumping:
		state = "jumping"
	elif is_crouching:
		state = "crouching"
	elif is_moving_forward or is_moving_backward or is_moving_left or is_moving_right:
		state = "running"

	emit_signal("movement_state_changed", state)
