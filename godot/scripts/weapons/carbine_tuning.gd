extends Node3D

## Carbine Weapon Tuning Script
## Defines variables for fire rate, damage, and recoil pattern.

@export var fire_rate: float = 10.0  # Rounds per second
@export var damage: int = 20         # Damage per shot
@export var recoil_pattern: Array = [Vector2(0.5, -0.5), Vector2(-0.5, 0.5)]  # Recoil vector pattern

func _ready() -> void:
	# Ensure the input actions are set up
	input_setup()

func input_setup() -> void:
	# Register necessary input actions if they don't exist
	if not InputMap.has_action("aim"):
		var aim_event := InputEventMouseButton.new()
		aim_event.button_index = MOUSE_BUTTON_RIGHT
		InputMap.add_action_with_event("aim", aim_event)

	if not InputMap.has_action("fire"):
		var fire_event := InputEventMouseButton.new()
		fire_event.button_index = MOUSE_BUTTON_LEFT
		InputMap.add_action_with_event("fire", fire_event)

func get_fire_rate() -> float:
	return fire_rate

func get_damage() -> int:
	return damage

func get_recoil_pattern() -> Array:
	return recoil_pattern
