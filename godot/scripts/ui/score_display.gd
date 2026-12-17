## Autoload this script as ScoreDisplay in the project settings.

extends Control

@export var color: Color = Color(1.0, 1.0, 1.0)

@onready var label: Label = $Label

func _ready() -> void:
	if not InputMap.has_action("tablet"):
		_key("tablet", KEY_TAB)
	
	label.text = "Score: 0"
	label.add_theme_color_override("font_color", color)
	
	# Center the label
	var size = get_size()
	label.rect_position = Vector2(size.x / 2, size.y / 2)
	label.rect_transform.origin = Vector2(label.rect_size.x / 2, label.rect_size.y / 2)

func update_score(score: int) -> void:
	label.text = "Score: " + str(score)

static func _key(action: String, code: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = code
	if not InputMap.action_has_event(action, ev):
		InputMap.action_add_event(action, ev)
