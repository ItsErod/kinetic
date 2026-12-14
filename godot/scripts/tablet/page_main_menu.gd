extends Control

# Palette constants
const BG_COLOR = Color(0.02, 0.04, 0.07)
const PANEL_COLOR = Color(0.06, 0.08, 0.11, 0.9)
const TEXT_COLOR = Color(0.92, 0.94, 0.96)
const MUTED_COLOR = Color(0.55, 0.6, 0.66)
const RED_COLOR = Color(1.0, 0.25, 0.2)
const BLUE_COLOR = Color(0.25, 0.55, 1.0)
const CYAN_COLOR = Color(0.3, 0.9, 1.0)

# UI elements
@onready var brand_block = Label.new()
@onready var menu_list = VBoxContainer.new()

var selected := 0

signal navigate(page_id: String, args: Dictionary)
signal action_requested(action_id: String, args: Dictionary)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	background_color = BG_COLOR
	
	# Brand block setup
	add_child(brand_block)
	brand_block.rect_min_size = Vector2i(427, 800)
	brand_block.alignment_horizontal = HORIZONTAL_ALIGNMENT_CENTER
	brand_block.alignment_vertical = VERTICAL_ALIGNMENT_CENTER
	brand_block.add_theme_font_override("font", get_font("Roboto-Bold", "res://fonts"))
	
	var kinetic_label = Label.new()
	kinetic_label.text = "KINETIC"
	kinetic_label.font_size = 96
	kinetic_label.add_color_override("font_color", TEXT_COLOR)
	brand_block.add_child(kinetic_label)
	
	var top_line = Control.new()
	top_line.rect_height = 2
	top_line.background_color = RED_COLOR
	brand_block.add_child(top_line)
	
	var bottom_line = Control.new()
	bottom_line.rect_height = 2
	bottom_line.background_color = BLUE_COLOR
	bottom_line.rect_position.y = 798
	brand_block.add_child(bottom_line)
	
	var version_label = Label.new()
	version_label.text = "v" + ProjectSettings.get_setting("application/config/version") as String
	version_label.font_size = 18
	version_label.add_color_override("font_color", MUTED_COLOR)
	version_label.rect_position.y = 775
	brand_block.add_child(version_label)
	
	var callsign_label = Label.new()
	callsign_label.font_size = 18
	callsign_label.add_color_override("font_color", MUTED_COLOR)
	callsign_label.rect_position.y = 790
	brand_block.add_child(callsign_label)
	
	# Menu list setup
	add_child(menu_list)
	menu_list.rect_min_size = Vector2i(853, 800)
	
	var items = [
		{"name": "PLAY", "subtitle": "Enter the hub"},
		{"name": "LOADOUT", "subtitle": "Primary, sidearm, blade, tactical"},
		{"name": "CUSTOMIZE", "subtitle": "Nanobot assembly"},
		{"name": "PROFILE", "subtitle": "Stats and records"},
		{"name": "LEADERBOARDS", "subtitle": "Online rankings"},
		{"name": "SETTINGS", "subtitle": "Graphics, audio, controls"},
		{"name": "QUIT", "subtitle": "Exit to desktop"}
	]
	
	for item in items:
		var panel = PanelContainer.new()
		panel.rect_height = 72
		panel.mouse_filter = MOUSE_FILTER_PASS
		panel.connect("mouse_entered", self, "_on_item_hover", [items.index(item)])
		panel.connect("mouse_exited", self, "_on_item_unhover")
		panel.connect("gui_input", self, "_on_item_click", [items.index(item)])
		
		var hbox = HBoxContainer.new()
		hbox.add_theme_style_override("panel", get_stylebox("Panel", "Button"))
		hbox.add_child(panel)
		
		var name_label = Label.new()
		name_label.text = item["name"]
		name_label.font_size = 28
		name_label.add_color_override("font_color", TEXT_COLOR)
		hbox.add_child(name_label)
		
		var subtitle_label = Label.new()
		subtitle_label.text = item["subtitle"]
		subtitle_label.font_size = 18
		subtitle_label.add_color_override("font_color", MUTED_COLOR)
		hbox.add_child(subtitle_label)
		
		menu_list.add_child(hbox)
	
	refresh()
	
	set_process(true)

func refresh() -> void:
	var profile_store = get_tree().get_first_node_in_group("profile_store")
	if profile_store and profile_store.has_method("get_player_name"):
		brand_block.get_child(3).text = profile_store.get_player_name()
	else:
		brand_block.get_child(3).text = "OPERATOR"

func handle_action(action: String) -> bool:
	match action:
		"up":
			selected = (selected - 1 + menu_list.get_child_count()) % menu_list.get_child_count()
			select_item(selected)
			return true
		"down":
			selected = (selected + 1) % menu_list.get_child_count()
			select_item(selected)
			return true
		"accept":
			select_item(selected)
			return true
		default:
			return false

func select_item(index: int) -> void:
	for i in range(menu_list.get_child_count()):
		var panel = menu_list.get_child(i).get_child(0)
		if i == index:
			panel.rect_min_size.x = 853
			panel.add_theme_color_override("focus_outline_modulate", CYAN_COLOR)
			panel.add_theme_style_override("panel", get_stylebox("PanelFocus", "Button"))
		else:
			panel.rect_min_size.x = 847
			panel.remove_theme_color_override("focus_outline_modulate")
			panel.remove_theme_style_override("panel")

func _on_item_hover(index: int) -> void:
	select_item(index)

func _on_item_unhover() -> void:
	select_item(selected)

func _on_item_click(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		select_item(index)
		handle_action("accept")

func on_shown(args: Dictionary) -> void:
	if args.has("in_match") and args["in_match"]:
		menu_list.get_child(0).get_child(1).get_child(0).text = "RESUME"
		menu_list.get_child(6).get_child(1).get_child(0).text = "LEAVE MATCH"

func page_title() -> String:
	return "MAIN MENU"

func self_test() -> bool:
	var test_passed := true
	
	# Test navigation signals
	navigate.connect(_test_navigate)
	action_requested.connect(_test_action_requested)
	
	# Simulate user input
	handle_action("down")
	handle_action("accept")
	
	# Check if the correct signal was emitted
	test_passed &= _test_navigate_called
	test_passed &= _test_action_requested_id == "play"
	
	# Reset for next test
	_test_navigate_called = false
	_test_action_requested_id = ""
	
	return test_passed

var _test_navigate_called := false
var _test_action_requested_id := ""

func _test_navigate(page_id: String, args: Dictionary) -> void:
	_test_navigate_called = true

func _test_action_requested(action_id: String, args: Dictionary) -> void:
	_test_action_requested_id = action_id
