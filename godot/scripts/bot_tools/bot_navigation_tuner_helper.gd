extends Node

@export var nav_speed: float = 5.0
@export var nav_accuracy: float = 0.1

signal tuning_updated(nav_speed: float, nav_accuracy: float)

func _ready() -> void:
	if not InputMap.has_action("bot_nav_increase_speed"):
		InputMap.add_action("bot_nav_increase_speed")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	if not InputMap.action_has_event("bot_nav_increase_speed", ev):
		InputMap.action_add_event("bot_nav_increase_speed", ev)
	
	if not InputMap.has_action("bot_nav_decrease_speed"):
		InputMap.add_action("bot_nav_decrease_speed")
	var ev2 := InputEventKey.new()
	ev2.physical_keycode = KEY_Q
	if not InputMap.action_has_event("bot_nav_decrease_speed", ev2):
		InputMap.action_add_event("bot_nav_decrease_speed", ev2)
	
	get_tree().connect("input", Callable(self._on_input))

func _on_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if Input.is_action_just_pressed("bot_nav_increase_speed"):
			nav_speed += 1.0
			emit_signal("tuning_updated", nav_speed, nav_accuracy)
		elif Input.is_action_just_pressed("bot_nav_decrease_speed"):
			nav_speed -= 1.0 if nav_speed > 1.0 else 0.0
			emit_signal("tuning_updated", nav_speed, nav_accuracy)

func _process(delta: float) -> void:
	pass
