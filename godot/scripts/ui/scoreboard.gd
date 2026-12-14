extends CanvasLayer

## Scoreboard UI shown while an input action "scoreboard" is held.
## Dark translucent panel centered, two columns red team and blue team, each row name, kills, deaths, score.
## Public func set_rows(red: Array, blue: Array) -> void where each entry is a Dictionary with keys name, kills, deaths.

@export var panel_color: Color = Color(0.06, 0.07, 0.09, 0.85)
@export var text_color: Color = Color(0.9, 0.9, 0.9)
@export var red_accent: Color = Color(1.0, 0.25, 0.2)
@export var blue_accent: Color = Color(0.25, 0.55, 1.0)

@onready var panel = Panel.new()
@onready var red_label = Label.new()
@onready var blue_label = Label.new()
@onready var red_grid = GridContainer.new()
@onready var blue_grid = GridContainer.new()

var red_team: Array = []
var blue_team: Array = []

func _ready() -> void:
	# Register the scoreboard input action
	if not InputMap.has_action("scoreboard"):
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_QUOTELEFT
		InputMap.add_action("scoreboard")
		InputMap.action_add_event("scoreboard", ev)

	# Setup the panel
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	panel.color = panel_color
	add_child(panel)

	# Setup the labels
	red_label.text = "RED TEAM"
	red_label.color = red_accent
	red_label.alignment = HORIZONTAL_ALIGNMENT_CENTER
	red_label.valign = VALIGN_TOP
	red_label.rect_min_size = Vector2(200, 30)
	red_label.rect_position = Vector2(0, 0)
	panel.add_child(red_label)

	blue_label.text = "BLUE TEAM"
	blue_label.color = blue_accent
	blue_label.alignment = HORIZONTAL_ALIGNMENT_CENTER
	blue_label.valign = VALIGN_TOP
	blue_label.rect_min_size = Vector2(200, 30)
	blue_label.rect_position = Vector2(200, 0)
	panel.add_child(blue_label)

	# Setup the grids
	red_grid.columns = 3
	red_grid.rect_min_size = Vector2(200, 100)
	red_grid.rect_position = Vector2(0, 30)
	red_grid.spacing = Vector2(10, 5)
	panel.add_child(red_grid)

	blue_grid.columns = 3
	blue_grid.rect_min_size = Vector2(200, 100)
	blue_grid.rect_position = Vector2(200, 30)
	blue_grid.spacing = Vector2(10, 5)
	panel.add_child(blue_grid)

	# Hide the panel by default
	visible = false

	# Add sample rows if none are set
	if red_team.size() == 0:
		red_team.append({"name": "Player1", "kills": 5, "deaths": 2})
		red_team.append({"name": "Player2", "kills": 3, "deaths": 1})
	if blue_team.size() == 0:
		blue_team.append({"name": "Player3", "kills": 4, "deaths": 3})
		blue_team.append({"name": "Player4", "kills": 2, "deaths": 0})

	# Update the scoreboard
	update_scoreboard()

	# Connect the input action to show/hide the scoreboard
	get_tree().connect("input", self, "_on_input")

func _on_input(event: InputEvent) -> void:
	if event is InputEventKey and event.action == "scoreboard":
		visible = not visible

func set_rows(red: Array, blue: Array) -> void:
	red_team = red
	blue_team = blue
	update_scoreboard()

func update_scoreboard() -> void:
	# Clear existing rows
	red_grid.clear()
	blue_grid.clear()

	# Add headers
	red_grid.add_child(_create_label("Name", text_color))
	red_grid.add_child(_create_label("Kills", text_color))
	red_grid.add_child(_create_label("Deaths", text_color))

	blue_grid.add_child(_create_label("Name", text_color))
	blue_grid.add_child(_create_label("Kills", text_color))
	blue_grid.add_child(_create_label("Deaths", text_color))

	# Add team members
	for member in red_team:
		red_grid.add_child(_create_label(member["name"], text_color))
		red_grid.add_child(_create_label(str(member["kills"]), text_color))
		red_grid.add_child(_create_label(str(member["deaths"]), text_color))

	for member in blue_team:
		blue_grid.add_child(_create_label(member["name"], text_color))
		blue_grid.add_child(_create_label(str(member["kills"]), text_color))
		blue_grid.add_child(_create_label(str(member["deaths"]), text_color))

	# Add totals row
	var red_kills_total = red_team.sum(item -> item["kills"])
	var red_deaths_total = red_team.sum(item -> item["deaths"])
	red_grid.add_child(_create_label("Total", text_color))
	red_grid.add_child(_create_label(str(red_kills_total), text_color))
	red_grid.add_child(_create_label(str(red_deaths_total), text_color))

	var blue_kills_total = blue_team.sum(item -> item["kills"])
	var blue_deaths_total = blue_team.sum(item -> item["deaths"])
	blue_grid.add_child(_create_label("Total", text_color))
	blue_grid.add_child(_create_label(str(blue_kills_total), text_color))
	blue_grid.add_child(_create_label(str(blue_deaths_total), text_color))

func _create_label(text: String, color: Color) -> Label:
	var label = Label.new()
	label.text = text
	label.color = color
	label.alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.valign = VALIGN_CENTER
	return label
