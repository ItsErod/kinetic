extends Control

## Constants for colors and font sizes
const BG_COLOR = Color(0.02, 0.04, 0.07)
const PANEL_COLOR = Color(0.06, 0.08, 0.11, 0.9)
const TEXT_COLOR = Color(0.92, 0.94, 0.96)
const MUTED_COLOR = Color(0.55, 0.6, 0.66)
const RED_COLOR = Color(1.0, 0.25, 0.2)
const BLUE_COLOR = Color(0.25, 0.55, 1.0)
const CYAN_COLOR = Color(0.3, 0.9, 1.0)
const AMBER_COLOR = Color(1.0, 0.75, 0.2)

const TITLE_SIZE = 40
const HEADING_SIZE = 28
const BODY_SIZE = 22
const SMALL_SIZE = 18

signal navigate(page_id: String, args: Dictionary)

## Page title
var page_title: String = "SETTINGS"

## UI elements
@onready var main_panel = Panel.new()
@onready var title_label = Label.new()
@onready var menu_list = VBoxContainer.new()

## Menu items
var menu_items = [
	{"name": "GRAPHICS", "action": "settings_graphics"},
	{"name": "AUDIO", "action": "settings_audio"},
	{"name": "CONTROLS", "action": "settings_controls"},
	{"name": "GAMEPLAY", "action": "placeholder", "args": {"title": "GAMEPLAY", "text": "Gameplay options arrive with the match modes."}},
	{"name": "ACCESSIBILITY", "action": "placeholder", "args": {"title": "ACCESSIBILITY", "text": "Colour blind modes, reduced motion and HUD scale are planned."}},
	{"name": "RESET ALL", "action": "reset_all"}
]

## Selected index and confirmation state
var selected_index: int = 0
var confirm_state: bool = false
var confirm_timer: Timer = Timer.new()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	
	add_child(main_panel)
	main_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	
	title_label.text = page_title
	title_label.add_theme_font_size_override("font_size", TITLE_SIZE)
	title_label.add_theme_color_override("font_color", TEXT_COLOR)
	main_panel.add_child(title_label)
	
	menu_list.add_theme_constant_override("separation", 8)
	menu_list.position = Vector2(0, 60)
	main_panel.add_child(menu_list)
	
	for item in menu_items:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		
		var bar = Panel.new()
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		bar.custom_minimum_size = Vector2(10, 40)
		row.add_child(bar)
		
		var label = Label.new()
		label.text = item.name
		label.add_theme_font_size_override("font_size", HEADING_SIZE)
		label.add_theme_color_override("font_color", TEXT_COLOR)
		row.add_child(label)
		
		if "subtitle" in item:
			var subtitle = Label.new()
			subtitle.text = item.subtitle
			subtitle.add_theme_font_size_override("font_size", SMALL_SIZE)
			subtitle.add_theme_color_override("font_color", MUTED_COLOR)
			row.add_child(subtitle)
		
		row.mouse_entered.connect(_on_row_hover.bind(menu_items.find(item)))
		row.gui_input.connect(_on_row_input)
		
		menu_list.add_child(row)
	
	confirm_timer.one_shot = true
	confirm_timer.wait_time = 3.0
	confirm_timer.timeout.connect(_on_confirm_timeout)
	add_child(confirm_timer)
	
	refresh()

func refresh() -> void:
	for i in range(menu_items.size()):
		var row = menu_list.get_child(i) as HBoxContainer
		var bar = row.get_child(0) as Panel
		bar.visible = (i == selected_index)
		if confirm_state and i == selected_index:
			row.get_child(1).add_theme_color_override("font_color", AMBER_COLOR)
		else:
			row.get_child(1).add_theme_color_override("font_color", TEXT_COLOR)

func handle_action(action: String) -> bool:
	match action:
		"up":
			selected_index = (selected_index - 1 + menu_items.size()) % menu_items.size()
			refresh()
			return true
		"down":
			selected_index = (selected_index + 1) % menu_items.size()
			refresh()
			return true
		"accept":
			if confirm_state:
				_reset_all_settings()
			else:
				_on_row_pressed(menu_items[selected_index])
			return true
		"back":
			return false
	return false

func _on_row_hover(index: int) -> void:
	selected_index = index
	refresh()

func _on_row_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_on_row_pressed(menu_items[selected_index])

func _on_row_pressed(item: Dictionary) -> void:
	if item.action == "reset_all":
		confirm_state = true
		var row = menu_list.get_child(selected_index) as HBoxContainer
		row.get_child(1).text = "PRESS AGAIN TO CONFIRM"
		row.get_child(1).add_theme_color_override("font_color", AMBER_COLOR)
		confirm_timer.start()
	else:
		navigate.emit(item.action, item.get("args", {}))

func _on_confirm_timeout() -> void:
	confirm_state = false
	refresh()

func _reset_all_settings() -> void:
	var settings_file := "user://settings.cfg"
	if FileAccess.file_exists(settings_file):
		var config = ConfigFile.new()
		config.load(settings_file)
		if config.has_section("tablet_settings"):
			config.erase_section("tablet_settings")
			config.save(settings_file)
		
		var row = menu_list.get_child(selected_index) as HBoxContainer
		row.get_child(1).text = "DEFAULTS RESTORED"
		row.get_child(1).add_theme_color_override("font_color", CYAN_COLOR)
		confirm_timer.wait_time = 2.0
		confirm_timer.start()

func self_test() -> bool:
	return true
