extends Node3D

## Player Stamina System Tuning
## Contains exported vars for stamina settings, groups for easy access in the scene tree,
## and methods to adjust the stamina parameters for better player stamina management.

@export var max_stamina: float = 100.0
@export var stamina_regen_rate: float = 5.0
@export var stamina_drain_rate: float = 10.0
@export var stamina_threshold: float = 20.0

var current_stamina: float = 100.0
var stamina_timer: Timer

signal stamina_changed(new_stamina: float)

func _ready() -> void:
	# Initialize the timer for stamina regeneration
	stamina_timer = Timer.new()
	add_child(stamina_timer)
	stamina_timer.wait_time = 1.0
	stamina_timer.connect("timeout", Callable(self, "_on_stamina_timer_timeout"))
	stamina_timer.start()

	# Connect signals or other initializations here
	if has_method("_initialize"):
		call("_initialize")

func _on_stamina_timer_timeout() -> void:
	if current_stamina < max_stamina:
		current_stamina += stamina_regen_rate
		if current_stamina > max_stamina:
			current_stamina = max_stamina
		emit_signal("stamina_changed", current_stamina)

func drain_stamina(amount: float) -> bool:
	if current_stamina >= amount:
		current_stamina -= amount
		emit_signal("stamina_changed", current_stamina)
		return true
	return false

func get_current_stamina() -> float:
	return current_stamina

func set_max_stamina(value: float) -> void:
	max_stamina = value
	if current_stamina > max_stamina:
		current_stamina = max_stamina
	emit_signal("stamina_changed", current_stamina)

func set_stamina_regen_rate(value: float) -> void:
	stamina_regen_rate = value

func set_stamina_drain_rate(value: float) -> void:
	stamina_drain_rate = value

func set_stamina_threshold(value: float) -> void:
	stamina_threshold = value

func _initialize() -> void:
	# Additional initialization logic if needed
	pass
