extends Control

signal tab_changed(index: int)

const TABS := ["LOADOUT", "MAP", "LOGS", "SETTINGS"]
const ACTIVE_COLOR := Color(0.25, 0.55, 1.0)
const LOG_TITLES := [
	"LOG 01 - Facility intake",
	"LOG 02 - Security breach",
	"LOG 03 - Power outage",
	"LOG 04 - Maintenance report",
	"LOG 05 - Research update",
]
const LOG_BODIES := [
	"Facility intake procedures completed.",
	"Security breach detected and contained.",
	"Power outage resolved; systems back online.",
	"Maintenance checks performed on all units.",
	"Research progress updated; new data acquired.",
]

var clock_label := Label.new()
var loadout_page := Control.new()
var map_page := Control.new()
var logs_page := Control.new()
var settings_page := Control.new()
var pages: Array[Control] = []
var buttons: Array[Button] = []
var button_group := ButtonGroup.new()
var log_text: RichTextLabel = null
var current_index: int = 0


func _ready() -> void:
	size = Vector2(800, 500)

	# Top bar
	var title_label := Label.new()
	title_label.text = "KINETIC // FIELD TABLET"
	title_label.custom_minimum_size = Vector2(200, 50)
	add_child(title_label)

	clock_label.position = Vector2(600, 0)
	clock_label.custom_minimum_size = Vector2(200, 50)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(clock_label)
	update_clock()
	var clock_timer := Timer.new()
	clock_timer.wait_time = 1.0
	clock_timer.autostart = true
	clock_timer.timeout.connect(update_clock)
	add_child(clock_timer)

	# Tabs
	for i in range(TABS.size()):
		var tab_button := Button.new()
		tab_button.text = TABS[i]
		tab_button.toggle_mode = true
		tab_button.button_group = button_group
		tab_button.custom_minimum_size = Vector2(200, 50)
		tab_button.position = Vector2(i * 200, 50)
		tab_button.pressed.connect(select_tab.bind(i))
		add_child(tab_button)
		buttons.append(tab_button)

	# Pages
	pages = [loadout_page, map_page, logs_page, settings_page]
	for page in pages:
		page.custom_minimum_size = Vector2(800, 400)
		page.size = Vector2(800, 400)
		page.position = Vector2(0, 100)
		add_child(page)
	map_page.draw.connect(_draw_map)

	_init_loadout_page()
	_init_logs_page()
	_init_settings_page()

	if not InputMap.has_action("tablet_next"):
		var ev_next := InputEventKey.new()
		ev_next.physical_keycode = KEY_Q
		InputMap.add_action("tablet_next")
		InputMap.action_add_event("tablet_next", ev_next)
	if not InputMap.has_action("tablet_prev"):
		var ev_prev := InputEventKey.new()
		ev_prev.physical_keycode = KEY_E
		InputMap.add_action("tablet_prev")
		InputMap.action_add_event("tablet_prev", ev_prev)

	buttons[0].button_pressed = true
	select_tab(0)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("tablet_next"):
		select_tab((current_index + 1) % TABS.size())
	elif event.is_action_pressed("tablet_prev"):
		select_tab((current_index - 1 + TABS.size()) % TABS.size())


func select_tab(index: int) -> void:
	current_index = index
	for i in range(buttons.size()):
		buttons[i].set_pressed_no_signal(i == index)
		buttons[i].modulate = ACTIVE_COLOR if i == index else Color.WHITE
	for i in range(pages.size()):
		pages[i].visible = i == index
	tab_changed.emit(index)


func update_clock() -> void:
	clock_label.text = Time.get_time_string_from_system()


# LOADOUT page content
func _init_loadout_page() -> void:
	var primary_weapon_label := Label.new()
	primary_weapon_label.text = "Carbine"
	primary_weapon_label.custom_minimum_size = Vector2(800, 50)
	primary_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_page.add_child(primary_weapon_label)

	var stats := ["Damage", "Fire rate", "Handling"]
	for i in range(stats.size()):
		var stat_label := Label.new()
		stat_label.text = stats[i]
		stat_label.position = Vector2(50, 70 + i * 30)
		loadout_page.add_child(stat_label)

		var progress_bar := ProgressBar.new()
		progress_bar.position = Vector2(150, 70 + i * 30)
		progress_bar.custom_minimum_size = Vector2(600, 20)
		loadout_page.add_child(progress_bar)

	var secondary_weapon_label := Label.new()
	secondary_weapon_label.text = "Sidearm"
	secondary_weapon_label.position = Vector2(0, 200)
	secondary_weapon_label.custom_minimum_size = Vector2(800, 50)
	secondary_weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_page.add_child(secondary_weapon_label)

	var gadget_label := Label.new()
	gadget_label.text = "Grapple (locked)"
	gadget_label.position = Vector2(0, 250)
	gadget_label.custom_minimum_size = Vector2(800, 50)
	gadget_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_page.add_child(gadget_label)


# MAP page content
func _draw_map() -> void:
	map_page.draw_rect(Rect2(Vector2.ZERO, map_page.size), Color(0.1, 0.1, 0.1))
	var rooms := [
		Rect2(Vector2(100, 20), Vector2(200, 170)),
		Rect2(Vector2(400, 20), Vector2(200, 170)),
		Rect2(Vector2(100, 210), Vector2(200, 170)),
		Rect2(Vector2(400, 210), Vector2(200, 170)),
	]
	var names := ["SPAWN", "RANGE", "WALL RUN", "MANTLE"]
	var font: Font = ThemeDB.fallback_font
	for i in range(rooms.size()):
		var room: Rect2 = rooms[i]
		map_page.draw_rect(room, Color(0.2, 0.2, 0.2))
		if font != null:
			map_page.draw_string(font, room.position + Vector2(10, 20), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	map_page.draw_circle(Vector2(150, 70), 5, Color.RED)


func _process(_delta: float) -> void:
	if map_page.visible:
		map_page.queue_redraw()


# LOGS page content
func _init_logs_page() -> void:
	var item_list := ItemList.new()
	item_list.custom_minimum_size = Vector2(800, 300)
	item_list.size = Vector2(800, 300)
	logs_page.add_child(item_list)
	for entry in LOG_TITLES:
		item_list.add_item(entry)
	item_list.item_selected.connect(log_entry_selected)

	log_text = RichTextLabel.new()
	log_text.name = "RichTextLabel"
	log_text.position = Vector2(0, 300)
	log_text.custom_minimum_size = Vector2(800, 100)
	log_text.size = Vector2(800, 100)
	log_text.add_theme_color_override("default_color", Color(1.0, 1.0, 1.0))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.06, 0.07, 0.09, 0.85)
	log_text.add_theme_stylebox_override("normal", bg)
	logs_page.add_child(log_text)


func log_entry_selected(index: int) -> void:
	if log_text == null or index < 0 or index >= LOG_BODIES.size():
		return
	log_text.clear()
	log_text.append_text(LOG_BODIES[index])


# SETTINGS page content
func _init_settings_page() -> void:
	var settings_label := Label.new()
	settings_label.text = "Settings are in the pause menu (P)"
	settings_label.custom_minimum_size = Vector2(800, 400)
	settings_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	settings_page.add_child(settings_label)
