extends CanvasLayer
@export var changes_path = "res://build_info.json"
@export var config_path = "user://whats_new.cfg"

var seen_version = ""
var original_mouse_mode = DisplayServer.MOUSE_MODE_VISIBLE
var build_info = {}
var config_file = ConfigFile.new()

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return

	input_setup()
	load_config()
	check_and_show_popup()

func input_setup() -> void:
	if not InputMap.has_action("whats_new"):
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_F2
		InputMap.add_action_with_event("whats_new", ev)

func load_config() -> void:
	if FileAccess.file_exists(config_path):
		config_file.load(config_path)
		if "seen" in config_file and "version" in config_file["seen"]:
			seen_version = config_file["seen"]["version"]

func check_and_show_popup() -> void:
	if not FileAccess.file_exists(changes_path):
		return

	var file = FileAccess.open(changes_path, FileAccess.READ)
	var json_str = file.get_as_text()
	file.close()

	build_info = JSON.parse_string(json_str).result
	if not build_info or not "changes" in build_info:
		return

	var current_version = build_info["version"]
	if current_version != seen_version:
		open()

func open() -> void:
	if $Panel:
		close()

	original_mouse_mode = DisplayServer.mouse_mode
	DisplayServer.mouse_mode = DisplayServer.MOUSE_MODE_VISIBLE

	var panel = Panel.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	panel.background_color = Color(0.06, 0.07, 0.09, 0.85)
	add_child(panel)

	var label_title = Label.new()
	label_title.text = "WHAT'S NEW"
	label_title.font_size = 24
	label_title.color = Color(1.0, 1.0, 1.0)
	label_title.rect_min_size = Vector2i(200, 30)
	label_title.valign = Control.ALIGN_CENTER
	label_title.halign = Control.ALIGN_CENTER
	panel.add_child(label_title)

	var label_changes = Label.new()
	label_changes.text = ""
	for change in build_info["changes"]:
		label_changes.text += "- " + change + "\n"

	label_changes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_changes.rect_min_size = Vector2i(400, 200)
	label_changes.valign = Control.ALIGN_TOP
	label_changes.halign = Control.ALIGN_LEFT
	label_changes.margin_top = 10
	panel.add_child(label_changes)

	var button_dismiss = Button.new()
	button_dismiss.text = "DISMISS"
	button_dismiss.rect_min_size = Vector2i(100, 30)
	button_dismiss.connect("pressed", callable(self.close))
	button_dismiss.valign = Control.ALIGN_BOTTOM
	button_dismiss.halign = Control.ALIGN_CENTER
	button_dismiss.margin_bottom = 10
	panel.add_child(button_dismiss)

	add_to_group("whats_new")

func close() -> void:
	if $Panel:
		remove_child($Panel)
	DisplayServer.mouse_mode = original_mouse_mode
	remove_from_group("whats_new")
	config_file["seen"]["version"] = build_info["version"]
	config_file.save(config_path)

func _input(event) -> void:
	if event is InputEventKey and (event.pressed and (event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_ESCAPE)):
		close()
	elif event is InputEventAction and event.action == "whats_new" and event.pressed:
		toggle_popup()

func toggle_popup() -> void:
	if $Panel:
		close()
	else:
		open()
