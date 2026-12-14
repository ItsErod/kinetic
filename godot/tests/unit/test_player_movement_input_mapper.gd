extends RefCounted

const InputSetup = preload("res://scripts/input_setup.gd")


func _check(action: String, key: Key, expected: bool = true, repeat: bool = false) -> bool:
	var saved: Dictionary = {}
	for name in InputMap.get_actions():
		saved[name] = InputMap.action_get_events(name)
	# Start with clean bindings so project settings cannot hide missing defaults.
	for name in saved:
		InputMap.action_erase_events(name)
	InputSetup.ensure()
	var event := InputEventKey.new()
	event.physical_keycode = key
	var passed := InputMap.has_action(action)
	if passed:
		passed = InputMap.action_has_event(action, event) == expected
	if repeat:
		var counts: Dictionary = {}
		for name in InputMap.get_actions():
			counts[name] = InputMap.action_get_events(name).size()
		InputSetup.ensure()
		passed = passed and InputMap.get_actions().size() == counts.size()
		for name in counts:
			passed = passed and InputMap.action_get_events(name).size() == counts[name]
	for name in InputMap.get_actions():
		if not saved.has(name):
			InputMap.erase_action(name)
		else:
			InputMap.action_erase_events(name)
			for original in saved[name]:
				InputMap.action_add_event(name, original)
	return passed


func test_forward_w() -> bool:
	return _check("move_forward", KEY_W)


func test_backward_s() -> bool:
	return _check("move_back", KEY_S)


func test_left_a() -> bool:
	return _check("move_left", KEY_A)


func test_right_d() -> bool:
	return _check("move_right", KEY_D)


func test_jump_space() -> bool:
	return _check("jump", KEY_SPACE)


func test_crouch_control() -> bool:
	return _check("crouch", KEY_CTRL)


func test_crouch_c() -> bool:
	return _check("crouch", KEY_C)


func test_walk_alt() -> bool:
	# Running is the default movement mode; Alt selects walking.
	return _check("walk", KEY_ALT)


func test_shift_does_not_select_walk() -> bool:
	return _check("walk", KEY_SHIFT, false)


func test_crouch_key_does_not_jump() -> bool:
	return _check("jump", KEY_C, false)


func test_backward_key_does_not_move_forward() -> bool:
	return _check("move_forward", KEY_S, false)


func test_repeated_setup_does_not_duplicate_bindings() -> bool:
	return _check("crouch", KEY_CTRL, true, true)
