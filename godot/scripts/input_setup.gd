extends RefCounted
## Registers the KINETIC input actions in code so no editor work is needed.

static func ensure() -> void:
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("jump", KEY_SPACE)
	_key("crouch", KEY_CTRL)
	_key("crouch", KEY_C)
	_key("walk", KEY_ALT)
	_key("reload", KEY_R)
	_key("tablet", KEY_TAB)
	_key("psx_toggle", KEY_F7)
	_mouse("fire", MOUSE_BUTTON_LEFT)
	_mouse("aim", MOUSE_BUTTON_RIGHT)


## Adds a new action to the InputMap if it doesn't already exist.
static func _action(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)


## Maps a keyboard key to an action.
static func _key(action: String, code: Key) -> void:
	_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)


## Maps a mouse button to an action.
static func _mouse(action: String, button: MouseButton) -> void:
	_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)
