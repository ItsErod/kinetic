## Autoload this script as OvercastLighting

extends Node3D

@export var ambient_light: Color = Color(0.5, 0.5, 0.5) # Grayish tone for overcast
@export var transition_speed: float = 1.0

var original_ambient_light: Color

func _ready():
	# Find the ambient light node
	var ambient = get_tree().get_first_node_in_group("ambient_light")
	if ambient and ambient.has_method("set_color"):
		original_ambient_light = ambient.get_color()
	
	# Connect to game events
	var game_events = get_tree().get_first_node_in_group("game_events")
	if game_events and game_events.has_method("connect"):
		game_events.connect("game_event_overcast", _on_game_event_overcast)
		game_events.connect("game_event_clear", _on_game_event_clear)

func _on_game_event_overcast():
	var ambient = get_tree().get_first_node_in_group("ambient_light")
	if ambient and ambient.has_method("set_color"):
		ambient.set_color(ambient_light)

func _on_game_event_clear():
	var ambient = get_tree().get_first_node_in_group("ambient_light")
	if ambient and ambient.has_method("set_color"):
		ambient.set_color(original_ambient_light)

func _process(delta: float):
	var ambient = get_tree().get_first_node_in_group("ambient_light")
	if ambient and ambient.has_method("set_color"):
		var current_color = ambient.get_color()
		if current_color != ambient_light:
			current_color.linear_interpolate(ambient_light, transition_speed * delta)
			ambient.set_color(current_color)
