extends Node3D

## Autoload this script as "HangingLamp" in the project settings.

@onready var light: Light3D = $Light
@onready var flicker_timer: Timer = Timer.new()

func _ready() -> void:
	if not InputMap.has_action("lamp_toggle"):
		InputMap.add_action("lamp_toggle")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_F5
	if not InputMap.action_has_event("lamp_toggle", ev):
		InputMap.action_add_event("lamp_toggle", ev)
	
	add_child(flicker_timer)
	flicker_timer.wait_time = 0.1
	flicker_timer.connect("timeout", _on_flicker_timeout)  # Removed callable()
	flicker_timer.start()
	
	# Set initial light intensity
	light.energy = 1000.0

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.action == "lamp_toggle":
		toggle_lamp()

func toggle_lamp() -> void:
	if light.visible:
		light.visible = false
	else:
		light.visible = true

func _on_flicker_timeout() -> void:
	if light.visible:
		var random_intensity = randf() * 0.5 + 0.75
		light.energy = random_intensity * 1000.0
