extends CanvasLayer

@onready var vbox := VBoxContainer.new()
@onready var font_res: Font = load("res://fonts/default_font.tres") if ResourceLoader.exists("res://fonts/default_font.tres") else null
@onready var kill_lines: Array[Label] = []

const KILL_COUNT = 5
const FADE_TIME = 6.0
const RED_COLOR = Color(1.0, 0.25, 0.2)
const BLUE_COLOR = Color(0.25, 0.55, 1.0)

func _ready() -> void:
	vbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.anchor_right = 1.0
	vbox.anchor_top = 0.0
	add_child(vbox)
	
	for i in range(KILL_COUNT):
		var label := Label.new()
		label.custom_minimum_size.y = 30
		label.text = ""
		label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
		if font_res != null:
			label.add_theme_font_override("font", font_res)
		vbox.add_child(label)
		kill_lines.append(label)
	
	if "kill-feed-demo" in OS.get_cmdline_user_args():
		add_kill("Player1", "Enemy1", "red", "Pistol", true)
	
	var game_events_nodes = get_tree().get_nodes_in_group("game_events")
	for node in game_events_nodes:
		if node.has_signal("kill"):
			node.connect("kill", add_kill)
	
	set_process(true)

func add_kill(killer: String, victim: String, killer_team: String, weapon: String, headshot: bool = false) -> void:
	var kill_message := ""
	
	if killer_team == "red":
		kill_message += "[color=" + RED_COLOR.to_html() + "]" + killer + "[/color]"
	elif killer_team == "blue":
		kill_message += "[color=" + BLUE_COLOR.to_html() + "]" + killer + "[/color]"
	
	kill_message += " eliminated [color=0.8,0.8,0.8]" + victim + "[/color] with "
	
	if killer_team == "red":
		kill_message += "[color=" + RED_COLOR.to_html() + "]" + weapon + "[/color]"
	elif killer_team == "blue":
		kill_message += "[color=" + BLUE_COLOR.to_html() + "]" + weapon + "[/color]"
	
	if headshot:
		kill_message += " [color=1.0,0.5,0.5][b][HS][/b][/color]"
	
	for i in range(KILL_COUNT):
		if kill_lines[i].text == "":
			kill_lines[i].text = kill_message
			kill_lines[i].modulate.a = 1.0
			break
	
	set_process(true)

func clear() -> void:
	for label in kill_lines:
		label.text = ""
		label.modulate.a = 0.0

func _process(delta: float) -> void:
	var any_active = false
	for label in kill_lines:
		if label.modulate.a > 0.0:
			any_active = true
			label.modulate.a -= delta / FADE_TIME
			if label.modulate.a < 0.0:
				label.modulate.a = 0.0
				label.text = ""
	
	if not any_active:
		set_process(false)
