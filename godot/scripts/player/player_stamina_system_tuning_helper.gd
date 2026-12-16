extends Node3D

## Player Stamina System Tuning Helper
## Contains signals for stamina adjustments, exported vars for stamina parameters, and groups for different stamina scenarios.

signal stamina_changed(new_stamina: float)

## Maximum stamina level the player can have.
@export var max_stamina: float = 100.0
## Rate at which stamina recovers over time.
@export var recovery_rate: float = 2.0
## Rate at which stamina is drained during actions.
@export var drain_rate: float = 5.0

## Current stamina level of the player.
var current_stamina: float = 0.0

## Initializes the player's stamina to maximum and starts processing.
func _ready() -> void:
	current_stamina = max_stamina
	set_process(true)

## Processes stamina recovery every frame.
func _process(delta: float) -> void:
	if current_stamina < max_stamina:
		current_stamina += recovery_rate * delta
		current_stamina = min(current_stamina, max_stamina)
	
	emit_signal("stamina_changed", current_stamina)

## Reduces the player's stamina by a specified amount.
func drain_stamina(amount: float) -> void:
	current_stamina -= amount
	current_stamina = max(0.0, current_stamina)
	emit_signal("stamina_changed", current_stamina)

## Refills the player's stamina to its maximum level.
func refill_stamina() -> void:
	current_stamina = max_stamina
	emit_signal("stamina_changed", current_stamina)
