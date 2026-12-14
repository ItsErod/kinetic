class_name QuietMode
extends RefCounted
## All mouse mode changes go through this guard, including restoring saved modes.

static var _checked := false
static var _quiet := false
static var _forced := false
static var _window_applied := false


static func is_quiet() -> bool:
	if not _checked:
		var args := OS.get_cmdline_args()
		args.append_array(OS.get_cmdline_user_args())
		_quiet = DisplayServer.get_name() == "headless" or OS.get_environment("KINETIC_QUIET") == "1"
		for arg in args:
			if arg.get_slice("=", 0) in ["--probe", "--quiet", "--write-movie", "--replay"]:
				_quiet = true
		_checked = true
	return _quiet or _forced


## Tests can force quiet behavior; releasing the override never disables detection.
static func force(enabled: bool) -> void:
	_forced = enabled


static func set_mouse_mode(mode: Input.MouseMode) -> void:
	if is_quiet() and mode in [Input.MOUSE_MODE_CAPTURED, Input.MOUSE_MODE_CONFINED, Input.MOUSE_MODE_CONFINED_HIDDEN]:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = mode


static func apply_window() -> void:
	if not is_quiet() or _window_applied:
		return
	_window_applied = true
	# The headless display server has no native window and does not support flags.
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, false)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_MOUSE_PASSTHROUGH, true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	print("quiet mode on")
