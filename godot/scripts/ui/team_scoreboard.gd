extends Node3D

## TeamScoreboard class that displays the scores for each team in a team deathmatch.
## Updates in real-time as scores change.

@export var scoreboard_width: float = 200.0
@export var scoreboard_height: float = 100.0
@export var panel_color: Color = Color(0.06, 0.07, 0.09, 0.85)
@export var text_color: Color = Color(0.9, 0.9, 0.9)
@export var accent_color: Color = Color(1.0, 0.25, 0.2)

signal score_updated(team: String, new_score: int)

var teams := {}
var panels := {}

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	var root := Control.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(root)

	var container := VBoxContainer.new()
	container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(container)

	for i in range(4): # Assuming up to 4 teams
		var team_name := "Team " + str(i + 1)
		teams[team_name] = 0
		panels[team_name] = _create_team_panel(team_name, container)

func _create_team_panel(team_name: String, parent: Node) -> Panel:
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(scoreboard_width, scoreboard_height)
	var style := StyleBoxFlat.new()
	style.bg_color = panel_color
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

	var label := Label.new()
	label.text = team_name + ": 0"
	label.add_theme_color_override("font_color", text_color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.custom_minimum_size = Vector2(scoreboard_width, scoreboard_height)
	panel.add_child(label)

	return panel

func update_score(team: String, score: int) -> void:
	if team in teams:
		teams[team] = score
		_update_label(team)
		emit_signal("score_updated", team, score)

func _update_label(team: String) -> void:
	if team in panels:
		var panel: Node = panels[team]
		var label := panel.get_children()[0] as Label
		if label != null:
			label.text = team + ": " + str(teams[team])
