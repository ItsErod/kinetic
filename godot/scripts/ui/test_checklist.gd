extends CanvasLayer
@export var layer := 108
@onready var config := ConfigFile.new()

const VERSION := "v1.0"
const CHECKBOX_HEIGHT := 20
const PANEL_WIDTH := 200
const PANEL_HEIGHT := 300
const TITLE_COLOR := Color(1.0, 0.25, 0.2)
const COUNTER_COLOR := Color(0.25, 0.55, 1.0)
const PANEL_COLOR := Color(0.06, 0.07, 0.09, 0.85)

var tests: Array = []
var checkboxes: Array = []

func _ready() -> void:
	group = "test_checklist"
	visible = false

	if not InputMap.has_action("test_checklist"):
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F1
		InputMap.add_action("test_checklist")
		InputMap.action_add_event("test_checklist", ev)

	get_tree().connect("input_event", self, "_on_input_event")

	load_tests()
	build_ui()
	save_config()
	toggle()
	progress()
	
func _on_input_event(scene: Node, event: InputEvent, shape_idx: int) -> void:
	if event is InputEventKey and event.pressed and event.action == "test_checklist":
		toggle()

func toggle() -> void:
	visible = not visible

func progress() -> Vector2i:
	var done := 0
	for checkbox in checkboxes:
		if checkbox.is_pressed():
			done += 1
	return Vector2i(done, tests.size())

func load_tests() -> void:
	var file_path := "res://build_info.json"
	if FileAccess.file_exists(file_path):
		var json_file := File.open(file_path)
		tests = JSON.parse(json_file.get_as_text()).result["tests"]
		json_file.close()
	else:
		tests = []

func build_ui() -> void:
	var panel := Panel.new()
	panel.rect_min_size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	panel.color = PANEL_COLOR
	add_child(panel)

	var title := Label.new()
	title.text = "WHAT TO TEST"
	title.color = TITLE_COLOR
	title.rect_position = Vector2(10, 10)
	title.rect_min_size = Vector2(PANEL_WIDTH - 20, CHECKBOX_HEIGHT)
	panel.add_child(title)

	var counter := Label.new()
	counter.text = "0 of 0 done"
	counter.color = COUNTER_COLOR
	counter.rect_position = Vector2(10, PANEL_HEIGHT - 30)
	counter.rect_min_size = Vector2(PANEL_WIDTH - 20, CHECKBOX_HEIGHT)
	panel.add_child(counter)

	if tests.size() == 0:
		var no_test_label := Label.new()
		no_test_label.text = "No test list for this build"
		no_test_label.color = Color(1.0, 1.0, 1.0)
		no_test_label.rect_position = Vector2(10, PANEL_HEIGHT / 2 - 10)
		no_test_label.rect_min_size = Vector2(PANEL_WIDTH - 20, CHECKBOX_HEIGHT)
		panel.add_child(no_test_label)
	else:
		for i in range(tests.size()):
			var checkbox := CheckBox.new()
			checkbox.text = tests[i]
			checkbox.rect_position = Vector2(10, 40 + i * CHECKBOX_HEIGHT)
			checkbox.rect_min_size = Vector2(PANEL_WIDTH - 20, CHECKBOX_HEIGHT)
			checkbox.connect("toggled", self, "_on_checkbox_toggled")
			panel.add_child(checkbox)
			checkboxes.append(checkbox)
			if config.has_section_key(VERSION, str(i)):
				checkbox.button_pressed = config.get_value(VERSION, str(i))

func save_config() -> void:
	if not config.file_exists():
		config.save(user://test_checklist.cfg)
	
	for i in range(checkboxes.size()):
		config.set_value(VERSION, str(i), checkboxes[i].is_pressed())
	config.save(user://test_checklist.cfg)

func _on_checkbox_toggled(button: Button) -> void:
	save_config()
	progress()
