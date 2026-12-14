extends CanvasLayer

## Scoreboard UI shown while an input action "scoreboard" is held.
## Dark translucent panel centered, two columns red team and blue team, each row name, kills, deaths.
## Public func set_rows(red: Array, blue: Array) -> void where each entry is a Dictionary with keys name, kills, deaths.

@export var panel_color: Color = Color(0.06, 0.07, 0.09, 0.85)
@export var text_color: Color = Color(0.9, 0.9, 0.9)
@export var red_accent: Color = Color(1.0, 0.25, 0.2)
@export var blue_accent: Color = Color(0.25, 0.55, 1.0)

var panel: Panel = Panel.new()
var red_label: Label = Label.new()
var blue_label: Label = Label.new()
var red_grid: GridContainer = GridContainer.new()
var blue_grid: GridContainer = GridContainer.new()

var red_team: Array = []
var blue_team: Array = []

func _ready() -> void:
	# Register the scoreboard input action
	if not InputMap.has_action("scoreboard"):
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_QUOTELEFT
		InputMap.add_action("scoreboard")
		InputMap.action_add_event("scoreboard", ev)

	# Setup the panel, centered
	var style := StyleBoxFlat.new()
	style.bg_color = panel_color
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(420, 260)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -210.0
	panel.offset_right = 210.0
	panel.offset_top = -130.0
	panel.offset_bottom = 130.0
	add_child(panel)

	# Setup the labels
	_setup_header(red_label, "RED TEAM", red_accent, Vector2(0, 0))
	_setup_header(blue_label, "BLUE TEAM", blue_accent, Vector2(210, 0))

	# Setup the grids
	_setup_grid(red_grid, Vector2(0, 30))
	_setup_grid(blue_grid, Vector2(210, 30))

	# Hide the scoreboard by default
	visible = false

	# Add sample rows if none are set
	if red_team.size() == 0:
		red_team.append({"name": "Player1", "kills": 5, "deaths": 2})
		red_team.append({"name": "Player2", "kills": 3, "deaths": 1})
	if blue_team.size() == 0:
		blue_team.append({"name": "Player3", "kills": 4, "deaths": 3})
		blue_team.append({"name": "Player4", "kills": 2, "deaths": 0})

	update_scoreboard()

func _setup_header(label: Label, text: String, color: Color, pos: Vector2) -> void:
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.custom_minimum_size = Vector2(210, 30)
	label.position = pos
	panel.add_child(label)

func _setup_grid(grid: GridContainer, pos: Vector2) -> void:
	grid.columns = 3
	grid.custom_minimum_size = Vector2(210, 100)
	grid.position = pos
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	panel.add_child(grid)

func _process(_delta: float) -> void:
	if InputMap.has_action("scoreboard"):
		visible = Input.is_action_pressed("scoreboard")

func set_rows(red: Array, blue: Array) -> void:
	red_team = red
	blue_team = blue
	update_scoreboard()

func update_scoreboard() -> void:
	_fill_grid(red_grid, red_team)
	_fill_grid(blue_grid, blue_team)

func _fill_grid(grid: GridContainer, team: Array) -> void:
	# Clear existing rows
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()

	# Add headers
	grid.add_child(_create_label("Name", text_color))
	grid.add_child(_create_label("Kills", text_color))
	grid.add_child(_create_label("Deaths", text_color))

	# Add team members and totals
	var kills_total: int = 0
	var deaths_total: int = 0
	for member in team:
		grid.add_child(_create_label(str(member.get("name", "")), text_color))
		grid.add_child(_create_label(str(member.get("kills", 0)), text_color))
		grid.add_child(_create_label(str(member.get("deaths", 0)), text_color))
		kills_total += int(member.get("kills", 0))
		deaths_total += int(member.get("deaths", 0))

	grid.add_child(_create_label("Total", text_color))
	grid.add_child(_create_label(str(kills_total), text_color))
	grid.add_child(_create_label(str(deaths_total), text_color))

func _create_label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label
