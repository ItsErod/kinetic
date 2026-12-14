extends CanvasLayer

const QuietMode = preload("res://scripts/debug/quiet_mode.gd")

@export var changes_path = "res://build_info.json"
@export var config_path = "user://whats_new.cfg"

var seen_version = ""
var original_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var build_info = {}
var config_file := ConfigFile.new()
var panel: Panel = null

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
		InputMap.add_action("whats_new")
		InputMap.action_add_event("whats_new", ev)

func load_config() -> void:
	if FileAccess.file_exists(config_path):
		if config_file.load(config_path) == OK:
			seen_version = str(config_file.get_value("seen", "version", ""))

func check_and_show_popup() -> void:
	if not FileAccess.file_exists(changes_path):
		return

	var file = FileAccess.open(changes_path, FileAccess.READ)
	if file == null:
		return
	var json_str = file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(json_str)
	if not (parsed is Dictionary) or not parsed.has("changes"):
		return
	build_info = parsed

	var current_version = str(build_info.get("version", ""))
	if current_version != seen_version:
		open()

func open() -> void:
	if panel != null:
		close()
	if not build_info.has("changes"):
		return

	original_mouse_mode = Input.mouse_mode
	QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	panel = Panel.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(440, 300)
	panel.position = Vector2(-220, -150)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.09, 0.85)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 10
	box.offset_top = 10
	box.offset_right = -10
	box.offset_bottom = -10
	panel.add_child(box)

	var label_title := Label.new()
	label_title.text = "WHAT'S NEW"
	label_title.add_theme_font_size_override("font_size", 24)
	label_title.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	label_title.custom_minimum_size = Vector2(200, 30)
	label_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label_title)

	var label_changes := Label.new()
	label_changes.text = ""
	for change in build_info["changes"]:
		label_changes.text += "- " + str(change) + "\n"
	label_changes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label_changes.custom_minimum_size = Vector2(400, 200)
	label_changes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	label_changes.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label_changes.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(label_changes)

	var button_dismiss := Button.new()
	button_dismiss.text = "DISMISS"
	button_dismiss.custom_minimum_size = Vector2(100, 30)
	button_dismiss.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button_dismiss.pressed.connect(close)
	box.add_child(button_dismiss)

	add_to_group("whats_new")

func close() -> void:
	if panel == null:
		return
	panel.queue_free()
	panel = null
	QuietMode.set_mouse_mode(original_mouse_mode)
	remove_from_group("whats_new")
	config_file.set_value("seen", "version", str(build_info.get("version", "")))
	config_file.save(config_path)

func _input(event: InputEvent) -> void:
	if panel != null and event is InputEventKey and event.pressed and (event.physical_keycode == KEY_ENTER or event.physical_keycode == KEY_ESCAPE):
		close()
	elif InputMap.has_action("whats_new") and event.is_action_pressed("whats_new"):
		toggle_popup()

func toggle_popup() -> void:
	if panel != null:
		close()
	else:
		open()
