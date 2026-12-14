extends CanvasLayer

const QuietMode = preload("res://scripts/debug/quiet_mode.gd")

const MENU_LAYER := 50

const PAUSE_GROUP_NAME := "pause_menu"
const RESUME_BUTTON_TEXT := "Resume"
const SETTINGS_BUTTON_TEXT := "Settings"
const RELOAD_HUB_BUTTON_TEXT := "Reload hub"
const QUIT_BUTTON_TEXT := "Quit to desktop"
const PAUSED_TITLE := "PAUSED"

var original_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var settings_menu: Node = null
var dim_rect: ColorRect = null
var buttons: Array[Button] = []

func _ready() -> void:
	layer = MENU_LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(PAUSE_GROUP_NAME)
	_register_pause_input_action()
	_build_ui()

func _register_pause_input_action() -> void:
	if not InputMap.has_action("pause_menu"):
		InputMap.add_action("pause_menu")
	var key_p_event := InputEventKey.new()
	key_p_event.physical_keycode = KEY_P
	if not InputMap.action_has_event("pause_menu", key_p_event):
		InputMap.action_add_event("pause_menu", key_p_event)

	var key_f10_event := InputEventKey.new()
	key_f10_event.physical_keycode = KEY_F10
	if not InputMap.action_has_event("pause_menu", key_f10_event):
		InputMap.action_add_event("pause_menu", key_f10_event)

func _build_ui() -> void:
	dim_rect = ColorRect.new()
	dim_rect.name = "ColorRect"
	dim_rect.color = Color(0.06, 0.07, 0.09, 0.85)
	dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim_rect)

	var vbox := VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	dim_rect.add_child(vbox)

	var title_label := Label.new()
	title_label.text = PAUSED_TITLE
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	vbox.add_child(title_label)

	var buttons_hbox := HBoxContainer.new()
	buttons_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(buttons_hbox)

	var resume_button := Button.new()
	resume_button.text = RESUME_BUTTON_TEXT
	resume_button.pressed.connect(_on_resume_pressed)
	buttons_hbox.add_child(resume_button)

	var settings_button := Button.new()
	settings_button.text = SETTINGS_BUTTON_TEXT
	if ResourceLoader.exists("res://scripts/ui/settings_menu.gd"):
		settings_button.pressed.connect(_on_settings_pressed)
	else:
		settings_button.disabled = true
	buttons_hbox.add_child(settings_button)

	var reload_hub_button := Button.new()
	reload_hub_button.text = RELOAD_HUB_BUTTON_TEXT
	reload_hub_button.pressed.connect(_on_reload_hub_pressed)
	buttons_hbox.add_child(reload_hub_button)

	var quit_button := Button.new()
	quit_button.text = QUIT_BUTTON_TEXT
	quit_button.pressed.connect(_on_quit_pressed)
	buttons_hbox.add_child(quit_button)

	buttons = [resume_button, settings_button, reload_hub_button, quit_button]
	dim_rect.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("pause_menu"):
		toggle_pause()

func toggle_pause() -> void:
	var tree := get_tree()
	if tree == null:
		return
	tree.paused = not tree.paused
	if tree.paused:
		original_mouse_mode = Input.mouse_mode
		QuietMode.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		if dim_rect != null:
			dim_rect.visible = true
	else:
		QuietMode.set_mouse_mode(original_mouse_mode)
		if dim_rect != null:
			dim_rect.visible = false

func _set_buttons_disabled(disabled: bool) -> void:
	for b in buttons:
		if is_instance_valid(b):
			b.disabled = disabled

func _on_resume_pressed() -> void:
	toggle_pause()

func _on_settings_pressed() -> void:
	if settings_menu == null:
		var script = load("res://scripts/ui/settings_menu.gd")
		if script == null:
			return
		settings_menu = script.new()
		add_child(settings_menu)
		if settings_menu.has_signal("closed"):
			settings_menu.connect("closed", _on_settings_closed)
	if "visible" in settings_menu:
		settings_menu.set("visible", true)
	_set_buttons_disabled(true)

func _on_settings_closed() -> void:
	_set_buttons_disabled(false)
	if settings_menu != null and "visible" in settings_menu:
		settings_menu.set("visible", false)

func _on_reload_hub_pressed() -> void:
	toggle_pause()
	get_tree().reload_current_scene()

func _on_quit_pressed() -> void:
	get_tree().quit()
