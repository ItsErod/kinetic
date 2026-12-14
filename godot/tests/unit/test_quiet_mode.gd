extends RefCounted

const QuietMode = preload("res://scripts/debug/quiet_mode.gd")


func test_quiet_mouse_modes() -> bool:
	var original: Input.MouseMode = Input.mouse_mode
	QuietMode.force(true)
	var passed := QuietMode.is_quiet()
	for mode in [Input.MOUSE_MODE_CAPTURED, Input.MOUSE_MODE_CONFINED, Input.MOUSE_MODE_CONFINED_HIDDEN]:
		QuietMode.set_mouse_mode(mode)
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			print("quiet mode must turn captured and confined requests into visible")
			passed = false
	QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		passed = false
	QuietMode.force(false)
	QuietMode.set_mouse_mode(original)
	return passed


func test_headless_detection_survives_override_reset() -> bool:
	QuietMode.force(true)
	QuietMode.force(false)
	return DisplayServer.get_name() != "headless" or QuietMode.is_quiet()
