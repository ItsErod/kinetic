extends Control

@onready var clock_label = Label.new()
@onready var loadout_page = Control.new()
@onready var map_page = Control.new()
@onready var logs_page = Control.new()
@onready var settings_page = Control.new()

signal tab_changed(index: int)

func _ready() -> void:
	set_size(Vector2(800, 500))

	# Top bar
	var title_label = Label.new()
	title_label.text = "KINETIC // FIELD TABLET"
	title_label.rect_min_size = Vector2(200, 50)
	add_child(title_label)

	clock_label.rect_position = Vector2(600, 0)
	clock_label.rect_min_size = Vector2(200, 50)
	clock_label.alignment = Label.ALIGN_RIGHT
	update_clock()
	add_child(clock_label)
	get_tree().create_timer(1.0).timeout.connect(update_clock)

	# Tabs
	var button_group = ButtonGroup.new()
	var tabs = ["LOADOUT", "MAP", "LOGS", "SETTINGS"]
	for i in range(tabs.size()):
		var tab_button = Button.new()
		tab_button.text = tabs[i]
		tab_button.toggle_mode = true
		tab_button.group = button_group
		if i == 0:
			tab_button.pressed = true
		tab_button.rect_min_size = Vector2(200, 50)
		tab_button.rect_position = Vector2(i * 200, 50)
		tab_button.modulate = Color(0.25, 0.55, 1.0) if i == 0 else Color.WHITE
		tab_button.pressed_changed.connect(tab_pressed)
		add_child(tab_button)

	# Pages
	loadout_page.rect_min_size = Vector2(800, 400)
	loadout_page.rect_position = Vector2(0, 100)
	add_child(loadout_page)
	map_page.rect_min_size = Vector2(800, 400)
	map_page.rect_position = Vector2(0, 100)
	map_page.visible = false
	add_child(map_page)
	logs_page.rect_min_size = Vector2(800, 400)
	logs_page.rect_position = Vector2(0, 100)
	logs_page.visible = false
	add_child(logs_page)
	settings_page.rect_min_size = Vector2(800, 400)
	settings_page.rect_position = Vector2(0, 100)
	settings_page.visible = false
	add_child(settings_page)

	select_tab(button_group.get_pressed_button_index())

	if InputMap.has_action("tablet_next") == false:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_Q
		InputMap.add_action_with_event("tablet_next", ev)
	if InputMap.has_action("tablet_prev") == false:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		InputMap.add_action_with_event("tablet_prev", ev)

	set_process_input(true)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and (event.is_action_pressed("tablet_next") or event.is_action_pressed("tablet_prev")):
		var current_index = button_group.get_pressed_button_index()
		var next_index = if event.is_action_pressed("tablet_next") then (current_index + 1) % 4 else (current_index - 1 + 4) % 4
		button_group.get_buttons()[next_index].pressed = true

func tab_pressed() -> void:
	var index = button_group.get_pressed_button_index()
	select_tab(index)

func select_tab(index: int) -> void:
	for i in range(4):
		var button = button_group.get_buttons()[i]
		button.modulate = Color(0.25, 0.55, 1.0) if i == index else Color.WHITE
		get_child(i + 1).visible = i == index
	emit_signal(tab_changed, index)

func update_clock() -> void:
	clock_label.text = Time.get_time_string_from_system()

# LOADOUT page content
func _init_loadout_page() -> void:
	var primary_weapon_label = Label.new()
	primary_weapon_label.text = "Carbine"
	primary_weapon_label.rect_min_size = Vector2(800, 50)
	primary_weapon_label.alignment = Label.ALIGN_CENTER
	loadout_page.add_child(primary_weapon_label)

	var stats = ["Damage", "Fire rate", "Handling"]
	for i in range(stats.size()):
		var stat_label = Label.new()
		stat_label.text = stats[i]
		stat_label.rect_position = Vector2(50, 70 + i * 30)
		loadout_page.add_child(stat_label)

		var progress_bar = ProgressBar.new()
		progress_bar.rect_position = Vector2(150, 70 + i * 30)
		progress_bar.rect_min_size = Vector2(600, 20)
		loadout_page.add_child(progress_bar)

	var secondary_weapon_label = Label.new()
	secondary_weapon_label.text = "Sidearm"
	secondary_weapon_label.rect_position = Vector2(50, 200)
	secondary_weapon_label.rect_min_size = Vector2(800, 50)
	secondary_weapon_label.alignment = Label.ALIGN_CENTER
	loadout_page.add_child(secondary_weapon_label)

	var gadget_label = Label.new()
	gadget_label.text = "Grapple (locked)"
	gadget_label.rect_position = Vector2(50, 250)
	gadget_label.rect_min_size = Vector2(800, 50)
	gadget_label.alignment = Label.ALIGN_CENTER
	loadout_page.add_child(gadget_label)

# MAP page content
func _draw() -> void:
	var outer_rect = Rect2(Vector2(), get_size())
	draw_rect(outer_rect, Color(0.1, 0.1, 0.1))

	var rooms = [
		Rect2(Vector2(100, 100), Vector2(200, 200)),
		Rect2(Vector2(400, 100), Vector2(200, 200)),
		Rect2(Vector2(100, 300), Vector2(200, 200)),
		Rect2(Vector2(400, 300), Vector2(200, 200))
	]

	for i in range(rooms.size()):
		var room = rooms[i]
		draw_rect(room, Color(0.2, 0.2, 0.2))
		draw_string(get_font("default", "Fonts/Default"), room.position + Vector2(10, 10), ["SPAWN", "RANGE", "WALL RUN", "MANTLE"][i], modulate=Color.WHITE)

	var you_dot_position = Vector2(150, 150)
	draw_circle(you_dot_position, 5, Color.RED)
	set_process(true)

func _process(delta: float) -> void:
	map_page.queue_redraw()

# LOGS page content
func _init_logs_page() -> void:
	var item_list = ItemList.new()
	item_list.rect_min_size = Vector2(800, 400)
	item_list.fixed_icon_size = Vector2(64, 64)
	logs_page.add_child(item_list)

	var log_entries = [
		"LOG 01 - Facility intake",
		"LOG 02 - Security breach",
		"LOG 03 - Power outage",
		"LOG 04 - Maintenance report",
		"LOG 05 - Research update"
	]

	for entry in log_entries:
		item_list.add_item(entry)

	item_list.item_selected.connect(log_entry_selected)

	var rich_text_label = RichTextLabel.new()
	rich_text_label.rect_position = Vector2(0, 400)
	rich_text_label.rect_min_size = Vector2(800, 100)
	rich_text_label.default_font_color = Color(1.0, 1.0, 1.0)
	rich_text_label.bkg_color = Color(0.06, 0.07, 0.09, 0.85)
	logs_page.add_child(rich_text_label)

func log_entry_selected(index: int) -> void:
	var log_entries = [
		"Facility intake procedures completed.",
		"Security breach detected and contained.",
		"Power outage resolved; systems back online.",
		"Maintenance checks performed on all units.",
		"Research progress updated; new data acquired."
	]
	var rich_text_label = logs_page.get_node("RichTextLabel")
	rich_text_label.clear()
	rich_text_label.append_text(log_entries[index])

# SETTINGS page content
func _init_settings_page() -> void:
	var settings_label = Label.new()
	settings_label.text = "Settings are in the pause menu (P)"
	settings_label.rect_min_size = Vector2(800, 400)
	settings_label.alignment = Label.ALIGN_CENTER
	settings_page.add_child(settings_label)

_init_loadout_page()
_init_logs_page()
_init_settings_page()
