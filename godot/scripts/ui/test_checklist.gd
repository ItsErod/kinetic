extends CanvasLayer

const VERSION := "v1.0"
const CFG_PATH := "user://test_checklist.cfg"
const CHECKBOX_HEIGHT := 20
const PANEL_WIDTH := 200
const PANEL_HEIGHT := 300
const TITLE_COLOR := Color(1.0, 0.25, 0.2)
const COUNTER_COLOR := Color(0.25, 0.55, 1.0)
const PANEL_COLOR := Color(0.06, 0.07, 0.09, 0.85)

var config := ConfigFile.new()
var tests: Array = []
var checkboxes: Array = []
var counter: Label = null

func _ready() -> void:
	layer = 108
	add_to_group("test_checklist")
	visible = false

	if not InputMap.has_action("test_checklist"):
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F1
		InputMap.add_action("test_checklist")
		InputMap.action_add_event("test_checklist", ev)

	config.load(CFG_PATH)
	load_tests()
	build_ui()
	update_counter()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("test_checklist"):
		toggle()

func toggle() -> void:
	visible = not visible

func progress() -> Vector2i:
	var done := 0
	for checkbox in checkboxes:
		if checkbox.button_pressed:
			done += 1
	return Vector2i(done, tests.size())

func load_tests() -> void:
	tests = []
	var file_path := "res://build_info.json"
	if not FileAccess.file_exists(file_path):
		return
	var f := FileAccess.open(file_path, FileAccess.READ)
	if f == null:
		return
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if data is Dictionary and data.has("tests") and data["tests"] is Array:
		for t in data["tests"]:
			tests.append(str(t))

func _make_label(text: String, color: Color, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.position = pos
	l.custom_minimum_size = Vector2(PANEL_WIDTH - 20, CHECKBOX_HEIGHT)
	return l

func build_ui() -> void:
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	panel.size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_COLOR
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	panel.add_child(_make_label("WHAT TO TEST", TITLE_COLOR, Vector2(10, 10)))

	counter = _make_label("0 of 0 done", COUNTER_COLOR, Vector2(10, PANEL_HEIGHT - 30))
	panel.add_child(counter)

	if tests.size() == 0:
		panel.add_child(_make_label("No test list for this build", Color(1.0, 1.0, 1.0), Vector2(10, PANEL_HEIGHT / 2.0 - 10.0)))
	else:
		for i in range(tests.size()):
			var checkbox := CheckBox.new()
			checkbox.text = tests[i]
			checkbox.position = Vector2(10, 40 + i * CHECKBOX_HEIGHT)
			checkbox.custom_minimum_size = Vector2(PANEL_WIDTH - 20, CHECKBOX_HEIGHT)
			if config.has_section_key(VERSION, str(i)):
				checkbox.button_pressed = bool(config.get_value(VERSION, str(i)))
			checkbox.toggled.connect(_on_checkbox_toggled)
			panel.add_child(checkbox)
			checkboxes.append(checkbox)

func update_counter() -> void:
	if counter == null:
		return
	var p := progress()
	counter.text = "%d of %d done" % [p.x, p.y]

func save_config() -> void:
	for i in range(checkboxes.size()):
		config.set_value(VERSION, str(i), checkboxes[i].button_pressed)
	config.save(CFG_PATH)

func _on_checkbox_toggled(_pressed: bool) -> void:
	save_config()
	update_counter()
