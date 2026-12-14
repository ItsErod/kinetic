extends Node3D

const InputSetup = preload("res://scripts/input_setup.gd")

## Player Movement Input Mapper Tuning Script
## Allows dynamic adjustment of player movement parameters through a UI.

@export var movement_speed: float = 5.0
@export var jump_force: float = 8.0
@export var slide_duration: float = 0.2

signal settings_changed(movement_speed: float, jump_force: float, slide_duration: float)

func _ready() -> void:
	# Ensure input actions are registered
	InputSetup.ensure()

	# Connect any necessary signals or initialize UI elements here
	# For this task, we assume the UI is handled elsewhere and only emit signals

func _process(delta: float) -> void:
	# Placeholder for any real-time adjustments or updates
	pass

func apply_settings() -> void:
	# Emit the signal with current settings
	emit_signal("settings_changed", movement_speed, jump_force, slide_duration)
