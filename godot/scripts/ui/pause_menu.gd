extends CanvasLayer

@export var layer: int = 50
process_mode = Node.PROCESS_MODE_ALWAYS

const PAUSE_GROUP_NAME := "pause_menu"
const RESUME_BUTTON_TEXT := "Resume"
const SETTINGS_BUTTON_TEXT := "Settings"
const RELOAD_HUB_BUTTON_TEXT := "Reload hub"
const QUIT_BUTTON_TEXT := "Quit to desktop"
const PAUSED_TITLE := "PAUSED"

var original_mouse_mode := Input.MOUSE_MODE_VISIBLE
var settings_menu: Node = null

func _ready() -> void:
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
	var dim_rect := ColorRect.new()
	dim_rect.color = Color(0.06, 0.07, 0.09, 0.85)
	add_child(dim_rect)
	
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = SIZE_EXPAND_FILL
	vbox.size_flags_vertical = SIZE_EXPAND_FILL
	dim_rect.add_child(vbox)
	
	var title_label := Label.new()
	title_label.text = PAUSED_TITLE
	title_label.alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.font_color = Color(1.0, 1.0, 1.0)
	vbox.add_child(title_label)
	
	var buttons_hbox := HBoxContainer.new()
	buttons_hbox.size_flags_horizontal = SIZE_EXPAND_FILL
	vbox.add_child(buttons_hbox)
	
	var resume_button := Button.new()
	resume_button.text = RESUME_BUTTON_TEXT
	resume_button.connect("pressed", self, "_on_resume_pressed")
	buttons_hbox.add_child(resume_button)
	
	var settings_button := Button.new()
	settings_button.text = SETTINGS_BUTTON_TEXT
	if ResourceLoader.exists("res://scripts/ui/settings_menu.gd"):
		settings_button.connect("pressed", self, "_on_settings_pressed")
	else:
		settings_button.disabled = true
	buttons_hbox.add_child(settings_button)
	
	var reload_hub_button := Button.new()
	reload_hub_button.text = RELOAD_HUB_BUTTON_TEXT
	reload_hub_button.connect("pressed", self, "_on_reload_hub_pressed")
	buttons_hbox.add_child(reload_hub_button)
	
	var quit_button := Button.new()
	quit_button.text = QUIT_BUTTON_TEXT
	quit_button.connect("pressed", self, "_on_quit_pressed")
	buttons_hbox.add_child(quit_button)
	
	dim_rect.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and InputMap.action_is_positive("pause_menu"):
		toggle_pause()

func toggle_pause() -> void:
	get_tree().paused = not get_tree().paused
	if get_tree().paused:
		original_mouse_mode = Input.mouse_mode
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		$ColorRect.visible = true
	else:
		Input.mouse_mode = original_mouse_mode
		$ColorRect.visible = false

func _on_resume_pressed() -> void:
	toggle_pause()

func _on_settings_pressed() -> void:
	if settings_menu == null:
		var script = load("res://scripts/ui/settings_menu.gd").new()
		settings_menu = script
		add_child(settings_menu)
		if settings_menu.has_signal("closed"):
			settings_menu.connect("closed", self, "_on_settings_closed")
	settings_menu.visible = true
	$ColorRect.get_node("VBoxContainer/HBoxContainer/ResumeButton").disabled = true
	$ColorRect.get_node("VBoxContainer/HBoxContainer/SettingsButton").disabled = true
	$ColorRect.get_node("VBoxContainer/HBoxContainer/ReloadHubButton").disabled = true
	$ColorRect.get_node("VBoxContainer/HBoxContainer/QuitButton").disabled = true

func _on_settings_closed() -> void:
	$ColorRect.get_node("VBoxContainer/HBoxContainer/ResumeButton").disabled = false
	$ColorRect.get_node("VBoxContainer/HBoxContainer/SettingsButton").disabled = false
	$ColorRect.get_node("VBoxContainer/HBoxContainer/ReloadHubButton").disabled = false
	$ColorRect.get_node("VBoxContainer/HBoxContainer/QuitButton").disabled = false
	settings_menu.visible = false

func _on_reload_hub_pressed() -> void:
	toggle_pause()
	get_tree().reload_current_scene()

func _on_quit_pressed() -> void:
	get_tree().quit()
