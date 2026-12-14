extends Control

## Palette constants
const BG_COLOR = Color(0.02, 0.04, 0.07)
const PANEL_COLOR = Color(0.06, 0.08, 0.11, 0.9)
const TEXT_COLOR = Color(0.92, 0.94, 0.96)
const MUTED_COLOR = Color(0.55, 0.6, 0.66)
const RED_COLOR = Color(1.0, 0.25, 0.2)
const BLUE_COLOR = Color(0.25, 0.55, 1.0)
const CYAN_COLOR = Color(0.3, 0.9, 1.0)
const AMBER_COLOR = Color(1.0, 0.75, 0.2)

## Font sizes
const TITLE_SIZE = 40
const HEADING_SIZE = 28
const BODY_SIZE = 22
const SMALL_SIZE = 18

var page_title: String = "PROFILE"
var selected_index: int = 0
var stats_tracker: Node = null
var profile_store: Node = null

@onready var callsign_label = Label.new()
@onready var team_preference_chip = Control.new()
@onready var stat_grid = GridContainer.new()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	background_color = BG_COLOR
	
	# Find nodes in groups
	stats_tracker = get_tree().get_first_node_in_group("stats_tracker")
	profile_store = get_tree().get_first_node_in_group("profile_store")
	
	# Build UI
	add_child(build_header())
	add_child(build_stat_grid())
	add_child(build_buttons())
	
	refresh()

func build_header() -> Control:
	var header = Control.new()
	header.size_flags_horizontal = SIZE_EXPAND_FILL
	header.size_flags_vertical = SIZE_SHRINK_CENTER
	header.add_theme_color_override("bg_color", PANEL_COLOR)
	
	callsign_label.text = "OPERATOR"
	callsign_label.font_size = TITLE_SIZE
	callsign_label.color = TEXT_COLOR
	callsign_label.valign = VALIGN_CENTER
	callsign_label.halign = HALIGN_LEFT
	callsign_label.rect_min_size = Vector2(0, 50)
	header.add_child(callsign_label)
	
	team_preference_chip.rect_min_size = Vector2(100, 30)
	team_preference_chip.add_theme_color_override("bg_color", MUTED_COLOR)
	team_preference_chip.add_theme_color_override("font_color", TEXT_COLOR)
	team_preference_chip.rect_position = Vector2(0, 10)
	team_preference_chip.rect_size = Vector2(100, 30)
	header.add_child(team_preference_chip)
	
	return header

func build_stat_grid() -> GridContainer:
	stat_grid.columns = 3
	stat_grid.spacing = 10
	stat_grid.size_flags_horizontal = SIZE_EXPAND_FILL
	stat_grid.size_flags_vertical = SIZE_EXPAND_FILL
	
	var stat_keys = ["kills", "deaths", "kd", "accuracy", "best_range_time", "time_played"]
	for key in stat_keys:
		var panel = Panel.new()
		panel.add_theme_color_override("bg_color", PANEL_COLOR)
		
		var label_key = Label.new()
		label_key.text = key.to_upper()
		label_key.font_size = SMALL_SIZE
		label_key.color = MUTED_COLOR
		label_key.valign = VALIGN_TOP
		label_key.halign = HALIGN_CENTER
		panel.add_child(label_key)
		
		var label_value = Label.new()
		label_value.text = "-"
		label_value.font_size = BODY_SIZE
		label_value.color = TEXT_COLOR
		label_value.valign = VALIGN_BOTTOM
		label_value.halign = HALIGN_CENTER
		panel.add_child(label_value)
		
		stat_grid.add_child(panel)
	
	return stat_grid

func build_buttons() -> Control:
	var buttons_container = HBoxContainer.new()
	buttons_container.size_flags_horizontal = SIZE_EXPAND_FILL
	buttons_container.size_flags_vertical = SIZE_SHRINK_CENTER
	buttons_container.spacing = 10
	
	var stats_button = Button.new()
	stats_button.text = "STATS"
	stats_button.rect_min_size = Vector2(100, 50)
	stats_button.connect("pressed", callable(self.navigate), ["stats", {}])
	buttons_container.add_child(stats_button)
	
	var back_button = Button.new()
	back_button.text = "BACK"
	back_button.rect_min_size = Vector2(100, 50)
	back_button.connect("pressed", callable(self.back_requested))
	buttons_container.add_child(back_button)
	
	return buttons_container

func refresh() -> void:
	if profile_store and profile_store.has_method("get_player_name"):
		callsign_label.text = profile_store.get_player_name()
	else:
		callsign_label.text = "OPERATOR"
	
	if profile_store and profile_store.has_method("get_team_preference"):
		var team_pref = profile_store.get_team_preference()
		if team_pref == "RED":
			team_preference_chip.modulate = RED_COLOR
		elif team_pref == "BLUE":
			team_preference_chip.modulate = BLUE_COLOR
		else:
			team_preference_chip.modulate = MUTED_COLOR
	else:
		team_preference_chip.modulate = MUTED_COLOR
	
	var stat_keys = ["kills", "deaths", "shots_hit", "shots_fired", "playtime_s"]
	for i in range(stat_grid.get_child_count()):
		var panel = stat_grid.get_child(i) as Panel
		var label_value = panel.get_child(1) as Label
		
		var key = stat_keys[i]
		var value = "-"
		
		if stats_tracker and stats_tracker.has_method("get_stat"):
			value = stats_tracker.get_stat(key, true)
			if key == "kd" and value != null:
				value = str(round(value, 1))
			elif key == "accuracy" and value != null:
				value = str(round(value * 100, 2)) + "%"
			elif key == "playtime_s" and value != null:
				var hours = int(value / 3600)
				var minutes = int((value % 3600) / 60)
				var seconds = int(value % 60)
				value = f"{hours:02}:{minutes:02}:{seconds:02}"
		
		label_value.text = value

func handle_action(action: String) -> bool:
	match action:
		"up":
			selected_index = max(selected_index - 1, 0)
			select_button()
			return true
		"down":
			selected_index = min(selected_index + 1, 5)
			select_button()
			return true
		"left":
			selected_index -= 3
			if selected_index < 0:
				selected_index += 6
			select_button()
			return true
		"right":
			selected_index += 3
			if selected_index >= 6:
				selected_index -= 6
			select_button()
			return true
		"accept":
			if selected_index == 5:
				navigate("stats", {})
			else:
				back_requested()
			return true
		"back":
			back_requested()
			return false
	
	return false

func select_button() -> void:
	for i in range(stat_grid.get_child_count()):
		var panel = stat_grid.get_child(i) as Panel
		if i == selected_index:
			panel.add_theme_color_override("bg_color", PANEL_COLOR.lighter(0.2))
			panel.rect_position.x -= 5
		else:
			panel.add_theme_color_override("bg_color", PANEL_COLOR)
			panel.rect_position.x = 0

func self_test() -> bool:
	refresh()
	return callsign_label.text != "" and team_preference_chip.modulate != Color.ZERO
