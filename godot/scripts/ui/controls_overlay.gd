## Wire as a child of the root CanvasLayer or add to the scene tree; it self-registers the "show_controls" action on F1.
class_name ControlsOverlay
extends CanvasLayer

const PANEL_COLOR := Color(0.06, 0.07, 0.09, 0.85)
const TEXT_COLOR := Color(0.92, 0.92, 0.90, 1.0)
const ACCENT_RED := Color(1.0, 0.25, 0.2, 1.0)

const ACTIONS: Array = [
	["move_forward", "Move Forward"],
	["move_back", "Move Back"],
	["move_left", "Move Left"],
	["move_right", "Move Right"],
	["jump", "Jump"],
	["crouch", "Slide"],
	["wall_run", "Wall Run"],
	["mantle", "Mantle"],
	["fire", "Shoot"],
	["reload", "Reload"],
	["tablet", "Tablet"],
]

var _panel: Panel
var _grid: GridContainer
var _visible_now := false

func _ready() -> void:
	layer = 100
	_register_action("show_controls", KEY_F1)
	_build_ui()
	_panel.visible = false

func _register_action(action: String, code: Key) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)

func _build_ui() -> void:
	_panel = Panel.new()
	_panel.name = "ControlsPanel"
	_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_panel.position = Vector2(0, 0)
	_panel.size = Vector2(640, 420)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	add_child(_panel)

	var style := StyleBoxFlat.new()
	style.bg_color = PANEL_COLOR
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = ACCENT_RED
	_panel.add_theme_stylebox_override("panel", style)

	var title := Label.new()
	title.text = "CONTROLS"
	title.add_theme_color_override("font_color", ACCENT_RED)
	title.add_theme_font_size_override("font_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_FILL
	_panel.add_child(title)

	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 8)
	_grid.position = Vector2(24, 48)
	_grid.size = Vector2(592, 348)
	_panel.add_child(_grid)

	for entry in ACTIONS:
		var action_name: String = entry[0]
		var label_text: String = entry[1]
		var key_label := Label.new()
		key_label.text = _key_name(action_name)
		key_label.add_theme_color_override("font_color", TEXT_COLOR)
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		key_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid.add_child(key_label)
		var desc_label := Label.new()
		desc_label.text = label_text
		desc_label.add_theme_color_override("font_color", TEXT_COLOR)
		desc_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid.add_child(desc_label)

func _key_name(action: String) -> String:
	if not InputMap.has_action(action):
		return "N/A"
	var events: Array = InputMap.action_get_events(action)
	for ev in events:
		if ev is InputEventKey and ev.physical_keycode != KEY_NONE:
			return _pretty_key(ev.physical_keycode)
		if ev is InputEventMouseButton and ev.button_index != MOUSE_BUTTON_LEFT:
			return _pretty_mouse(ev.button_index)
	return "N/A"

func _pretty_key(code: Key) -> String:
	match code:
		KEY_W: return "W"
		KEY_A: return "A"
		KEY_S: return "S"
		KEY_D: return "D"
		KEY_SPACE: return "SPACE"
		KEY_CTRL: return "CTRL"
		KEY_C: return "C"
		KEY_ALT: return "ALT"
		KEY_R: return "R"
		KEY_TAB: return "TAB"
		KEY_F1: return "F1"
		KEY_F2: return "F2"
		KEY_F3: return "F3"
		KEY_F4: return "F4"
		KEY_F5: return "F5"
		KEY_F6: return "F6"
		KEY_F7: return "F7"
		KEY_F8: return "F8"
		KEY_F9: return "F9"
		KEY_F10: return "F10"
		KEY_F11: return "F11"
		KEY_F12: return "F12"
		KEY_Q: return "Q"
		KEY_E: return "E"
		KEY_F: return "F"
		KEY_G: return "G"
		KEY_H: return "H"
		KEY_J: return "J"
		KEY_K: return "K"
		KEY_L: return "L"
		KEY_Z: return "Z"
		KEY_X: return "X"
		KEY_1: return "1"
		KEY_2: return "2"
		KEY_3: return "3"
		KEY_4: return "4"
		KEY_5: return "5"
		KEY_6: return "6"
		KEY_7: return "7"
		KEY_8: return "8"
		KEY_9: return "9"
		KEY_0: return "0"
		KEY_SHIFT: return "SHIFT"
		KEY_ESCAPE: return "ESC"
		KEY_ENTER: return "ENTER"
		KEY_UP: return "UP"
		KEY_DOWN: return "DOWN"
		KEY_LEFT: return "LEFT"
		KEY_RIGHT: return "RIGHT"
		_: return "KEY"

func _pretty_mouse(button: MouseButton) -> String:
	match button:
		MOUSE_BUTTON_LEFT: return "LMB"
		MOUSE_BUTTON_RIGHT: return "RMB"
		MOUSE_BUTTON_MIDDLE: return "MMB"
		_: return "MOUSE"

func _process(_delta: float) -> void:
	if not InputMap.has_action("show_controls"):
		return
	var pressed := Input.is_action_just_pressed("show_controls")
	var released := Input.is_action_just_released("show_controls")
	if pressed and not _visible_now:
		_visible_now = true
		_panel.visible = true
	elif released and _visible_now:
		_visible_now = false
		_panel.visible = false
