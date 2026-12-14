extends CanvasLayer

@export var panel_color := Color(0.06, 0.07, 0.09, 0.85)
@export var text_color := Color(1.0, 1.0, 1.0)
@export var accent_red := Color(1.0, 0.25, 0.2)
@export var accent_blue := Color(0.25, 0.55, 1.0)

var visible = false
var input_rebinding = ""
var default_bindings: Dictionary = {}

func _ready() -> void:
	_load_bindings()
	_build_ui()

func toggle() -> void:
	visible = not visible
	$Panel.visible = visible
	if visible:
		get_tree().call_group("input_rebind", "show")
	else:
		get_tree().call_group("input_rebind", "hide")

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

	var y_offset = 30
	for action in actions:
		var label = Label.new()
		label.text = action.capitalize()
		label.color = text_color
		label.rect_min_size = Vector2(200, 30)
		label.position = Vector2(50, y_offset)
		$Panel.add_child(label)

		var binding_label = Label.new()
		binding_label.text = _get_binding_text(action)
		binding_label.color = accent_blue
		binding_label.rect_min_size = Vector2(150, 30)
		binding_label.position = Vector2(260, y_offset)
		$Panel.add_child(binding_label)

		var button = Button.new()
		button.text = "Rebind"
		button.color = accent_red
		button.rect_min_size = Vector2(100, 30)
		button.position = Vector2(420, y_offset)
		button.connect("pressed", self, "_on_rebind_button_pressed", [action])
		$Panel.add_child(button)

		y_offset += 40

	var reset_button = Button.new()
	reset_button.text = "Reset to Defaults"
	reset_button.color = accent_red
	reset_button.rect_min_size = Vector2(200, 30)
	reset_button.position = Vector2(50, y_offset + 20)
	reset_button.connect("pressed", self, "_reset_to_defaults")
	$Panel.add_child(reset_button)

func _load_bindings() -> void:
	var config = ConfigFile.new()
	if FileAccess.file_exists(user://bindings.cfg"):
		config.load(user://bindings.cfg")
		for action in InputMap.get_action_list():
			default_bindings[action] = InputMap.get_action_events(action).duplicate()

func _save_bindings() -> void:
	var config = ConfigFile.new()
	for action in InputMap.get_action_list():
		var events = InputMap.get_action_events(action)
		config.set_value("Bindings", action, events)
	config.save(user://bindings.cfg")

func _get_binding_text(action: String) -> String:
	var events = InputMap.get_action_events(action)
	var text = ""
	for event in events:
		if event is InputEventKey:
			text += event.as_text()
		elif event is InputEventMouseButton:
			text += "Mouse " + str(event.button_index)
	return text

func _on_rebind_button_pressed(action: String) -> void:
	input_rebinding = action
	get_tree().call_group("input_rebind", "hide")
	set_process_input(true)

func _process(delta: float) -> void:
	if input_rebinding != "":
		var ev := get_viewport().get_last_input()
		if ev is InputEventKey and ev.physical_keycode != KEY_ESCAPE:
			_bind_action(input_rebinding, ev)
			input_rebinding = ""
			toggle()
			set_process_input(false)
		elif ev is InputEventMouseButton and ev.button_index > 0:
			_bind_action(input_rebinding, ev)
			input_rebinding = ""
			toggle()
			set_process_input(false)

func _bind_action(action: String, ev: InputEvent) -> void:
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, ev)
	$Panel.get_node(action.capitalize()).get_child(1).text = _get_binding_text(action)
	_save_bindings()

func _reset_to_defaults() -> void:
	for action in default_bindings.keys():
		InputMap.action_erase_events(action)
		for ev in default_bindings[action]:
			InputMap.action_add_event(action, ev)
		$Panel.get_node(action.capitalize()).get_child(1).text = _get_binding_text(action)
	_save_bindings()
