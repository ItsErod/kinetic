extends CanvasLayer

@export var panel_color := Color(0.06, 0.07, 0.09, 0.85)
@export var text_color := Color(1.0, 1.0, 1.0)
@export var accent_red := Color(1.0, 0.25, 0.2)
@export var accent_blue := Color(0.25, 0.55, 1.0)

const CFG_PATH := "user://bindings.cfg"

var input_rebinding := ""
var default_bindings: Dictionary = {}
var _panel: Panel
var _binding_labels: Dictionary = {}

func _ready() -> void:
	add_to_group("input_rebind")
	_load_bindings()
	_build_ui()
	visible = false
	set_process_input(false)

func toggle() -> void:
	visible = not visible
	_panel.visible = visible

func _build_ui() -> void:
	var actions = [
		"move_forward",
		"move_back",
		"move_left",
		"move_right",
		"jump",
		"crouch",
		"walk",
		"reload",
		"tablet",
		"fire",
		"aim"
	]

	_panel = get_node_or_null("Panel") as Panel
	if _panel == null:
		_panel = Panel.new()
		_panel.name = "Panel"
		_panel.position = Vector2(40, 40)
		_panel.size = Vector2(560, 40 * actions.size() + 100)
		var sb := StyleBoxFlat.new()
		sb.bg_color = panel_color
		_panel.add_theme_stylebox_override("panel", sb)
		add_child(_panel)

	var y_offset = 30
	for action in actions:
		var label = Label.new()
		label.text = action.capitalize()
		label.add_theme_color_override("font_color", text_color)
		label.custom_minimum_size = Vector2(200, 30)
		label.position = Vector2(50, y_offset)
		_panel.add_child(label)

		var binding_label = Label.new()
		binding_label.text = _get_binding_text(action)
		binding_label.add_theme_color_override("font_color", accent_blue)
		binding_label.custom_minimum_size = Vector2(150, 30)
		binding_label.position = Vector2(260, y_offset)
		_panel.add_child(binding_label)
		_binding_labels[action] = binding_label

		var button = Button.new()
		button.text = "Rebind"
		button.add_theme_color_override("font_color", accent_red)
		button.custom_minimum_size = Vector2(100, 30)
		button.position = Vector2(420, y_offset)
		button.pressed.connect(_on_rebind_button_pressed.bind(action))
		_panel.add_child(button)

		y_offset += 40

	var reset_button = Button.new()
	reset_button.text = "Reset to Defaults"
	reset_button.add_theme_color_override("font_color", accent_red)
	reset_button.custom_minimum_size = Vector2(200, 30)
	reset_button.position = Vector2(50, y_offset + 20)
	reset_button.pressed.connect(_reset_to_defaults)
	_panel.add_child(reset_button)

func _load_bindings() -> void:
	# Snapshot project defaults before applying saved overrides.
	for action in InputMap.get_actions():
		default_bindings[action] = InputMap.action_get_events(action).duplicate()
	var config = ConfigFile.new()
	if FileAccess.file_exists(CFG_PATH) and config.load(CFG_PATH) == OK:
		if config.has_section("Bindings"):
			for action in config.get_section_keys("Bindings"):
				if not InputMap.has_action(action):
					continue
				var events = config.get_value("Bindings", action, [])
				if events is Array:
					InputMap.action_erase_events(action)
					for ev in events:
						if ev is InputEvent:
							InputMap.action_add_event(action, ev)

func _save_bindings() -> void:
	var config = ConfigFile.new()
	for action in InputMap.get_actions():
		var events = InputMap.action_get_events(action)
		config.set_value("Bindings", action, events)
	config.save(CFG_PATH)

func _get_binding_text(action: String) -> String:
	if not InputMap.has_action(action):
		return ""
	var events = InputMap.action_get_events(action)
	var text = ""
	for event in events:
		if text != "":
			text += ", "
		if event is InputEventKey:
			text += event.as_text()
		elif event is InputEventMouseButton:
			text += "Mouse " + str(event.button_index)
	return text

func _on_rebind_button_pressed(action: String) -> void:
	input_rebinding = action
	set_process_input(true)

func _input(ev: InputEvent) -> void:
	if input_rebinding == "":
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode == KEY_ESCAPE:
			input_rebinding = ""
		else:
			_bind_action(input_rebinding, ev)
			input_rebinding = ""
		set_process_input(false)
		get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index > 0:
		_bind_action(input_rebinding, ev)
		input_rebinding = ""
		set_process_input(false)
		get_viewport().set_input_as_handled()

func _bind_action(action: String, ev: InputEvent) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, ev)
	if _binding_labels.has(action):
		_binding_labels[action].text = _get_binding_text(action)
	_save_bindings()

func _reset_to_defaults() -> void:
	for action in default_bindings.keys():
		InputMap.action_erase_events(action)
		for ev in default_bindings[action]:
			InputMap.action_add_event(action, ev)
		if _binding_labels.has(action):
			_binding_labels[action].text = _get_binding_text(action)
	_save_bindings()
