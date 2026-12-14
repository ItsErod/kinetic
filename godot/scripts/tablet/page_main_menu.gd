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
var brand_block := VBoxContainer.new()
var menu_list := VBoxContainer.new()
var callsign_label: Label

var selected := 0

signal navigate(page_id: String, args: Dictionary)
signal action_requested(action_id: String, args: Dictionary)

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG_COLOR
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	
	# Brand block setup
	add_child(brand_block)
	brand_block.custom_minimum_size = Vector2(427, 800)
	brand_block.alignment = BoxContainer.ALIGNMENT_CENTER
	
	var kinetic_label = Label.new()
	kinetic_label.text = "KINETIC"
	kinetic_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kinetic_label.add_theme_font_size_override("font_size", 96)
	kinetic_label.add_theme_color_override("font_color", TEXT_COLOR)
	brand_block.add_child(kinetic_label)
	
	var top_line := ColorRect.new()
	top_line.custom_minimum_size = Vector2(0, 2)
	top_line.color = RED_COLOR
	brand_block.add_child(top_line)
	
	var bottom_line := ColorRect.new()
	bottom_line.custom_minimum_size = Vector2(0, 2)
	bottom_line.color = BLUE_COLOR
	brand_block.add_child(bottom_line)
	
	var version_label = Label.new()
	version_label.text = "v" + str(ProjectSettings.get_setting("application/config/version", "0.1"))
	version_label.add_theme_font_size_override("font_size", 18)
	version_label.add_theme_color_override("font_color", MUTED_COLOR)
	brand_block.add_child(version_label)
	
	callsign_label = Label.new()
	callsign_label.add_theme_font_size_override("font_size", 18)
	callsign_label.add_theme_color_override("font_color", MUTED_COLOR)
	brand_block.add_child(callsign_label)
	
	# Menu list setup
	add_child(menu_list)
	menu_list.custom_minimum_size = Vector2(853, 800)
	menu_list.position = Vector2(427, 0)
	
	var items = [
		{"name": "PLAY", "subtitle": "Enter the hub"},
		{"name": "LOADOUT", "subtitle": "Primary, sidearm, blade, tactical"},
		{"name": "CUSTOMIZE", "subtitle": "Nanobot assembly"},
		{"name": "PROFILE", "subtitle": "Stats and records"},
		{"name": "LEADERBOARDS", "subtitle": "Online rankings"},
		{"name": "SETTINGS", "subtitle": "Graphics, audio, controls"},
		{"name": "QUIT", "subtitle": "Exit to desktop"}
	]
	
	for i in range(items.size()):
		var item: Dictionary = items[i]
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(847, 72)
		panel.mouse_filter = MOUSE_FILTER_PASS
		panel.mouse_entered.connect(_on_item_hover.bind(i))
		panel.mouse_exited.connect(_on_item_unhover)
		panel.gui_input.connect(_on_item_click.bind(i))
		
		var hbox := HBoxContainer.new()
		hbox.add_child(panel)
		
		var name_label = Label.new()
		name_label.text = item["name"]
		name_label.add_theme_font_size_override("font_size", 28)
		name_label.add_theme_color_override("font_color", TEXT_COLOR)
		hbox.add_child(name_label)
		
		var subtitle_label = Label.new()
		subtitle_label.text = item["subtitle"]
		subtitle_label.add_theme_font_size_override("font_size", 18)
		subtitle_label.add_theme_color_override("font_color", MUTED_COLOR)
		hbox.add_child(subtitle_label)
		
		menu_list.add_child(hbox)
	
	refresh()
	
	set_process(true)

func refresh() -> void:
	var profile_store = get_tree().get_first_node_in_group("profile_store")
	if profile_store and profile_store.has_method("get_player_name"):
		callsign_label.text = str(profile_store.get_player_name())
	else:
		callsign_label.text = "OPERATOR"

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
			_activate(selected)
			return true
		_:
			return false

func select_item(index: int) -> void:
	for i in range(menu_list.get_child_count()):
		var panel = menu_list.get_child(i).get_child(0)
		if i == index:
			panel.custom_minimum_size.x = 853
			var sb := StyleBoxFlat.new()
			sb.bg_color = PANEL_COLOR
			sb.border_color = CYAN_COLOR
			sb.border_width_left = 3
			panel.add_theme_stylebox_override("panel", sb)
		else:
			panel.custom_minimum_size.x = 847
			panel.remove_theme_stylebox_override("panel")

func _activate(index: int) -> void:
	var ids := ["play", "loadout", "customize", "profile", "leaderboards", "settings", "quit"]
	if index < 0 or index >= ids.size():
		return
	var id: String = ids[index]
	if id == "play" or id == "quit":
		action_requested.emit(id, {})
	else:
		navigate.emit(id, {})


func _on_item_hover(index: int) -> void:
	select_item(index)

func _on_item_unhover() -> void:
	select_item(selected)

func _on_item_click(event: InputEvent, index: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		selected = index
		handle_action("accept")

func on_shown(args: Dictionary) -> void:
	if args.has("in_match") and args["in_match"]:
		(menu_list.get_child(0).get_child(1) as Label).text = "RESUME"
		(menu_list.get_child(6).get_child(1) as Label).text = "LEAVE MATCH"

func page_title() -> String:
	return "MAIN MENU"

func self_test() -> bool:
	var test_passed := true
	
	# Test navigation signals
	if not navigate.is_connected(_test_navigate):
		navigate.connect(_test_navigate)
	if not action_requested.is_connected(_test_action_requested):
		action_requested.connect(_test_action_requested)

	# Simulate user input: accept on PLAY, then down + accept on LOADOUT
	selected = 0
	handle_action("accept")
	test_passed = test_passed and _test_action_requested_id == "play"
	handle_action("down")
	handle_action("accept")
	test_passed = test_passed and _test_navigate_called
	selected = 0

	# Reset for next test
	_test_navigate_called = false
	_test_action_requested_id = ""
	
	return test_passed

var _test_navigate_called := false
var _test_action_requested_id := ""

func _test_navigate(_page_id: String, _args: Dictionary) -> void:
	_test_navigate_called = true

func _test_action_requested(action_id: String, _args: Dictionary) -> void:
	_test_action_requested_id = action_id
