## Manages player health, including taking damage and regenerating health.
extends Node

## HealthSystem manages player health, including taking damage and regenerating health.
## Signals are emitted when health changes or damage is taken.

@export var max_health: int = 100
## Reduction factor for incoming damage.
@export var damage_resistance: float = 0.5
## Rate at which health regenerates per second.
@export var regeneration_rate: float = 1.0

## Emitted when the player's health changes.
signal health_changed(new_health: int)
## Emitted when the player takes damage.
signal damage_taken(amount: int)

## Current health of the player.
var current_health: int

## Initializes the player's health to maximum and emits a signal.
func _ready() -> void:
	current_health = max_health
	emit_signal("health_changed", current_health)

## Applies damage to the player after reducing it by resistance.
func take_damage(amount: int) -> void:
	# Checks if the incoming damage amount is non-positive, skipping further processing if true.
	if amount <= 0:
		return
	
	## Calculates the effective damage based on resistance.
	var effective_damage = round(amount * damage_resistance)
	current_health -= effective_damage
	
	# Ensures that health does not drop below zero.
	if current_health < 0:
		current_health = 0
	
	emit_signal("damage_taken", effective_damage)
	emit_signal("health_changed", current_health)

## Regenerates the player's health over time.
func regenerate_health(delta: float) -> void:
	# Prevents health from exceeding the maximum allowed value.
	if current_health >= max_health:
		return
	
	current_health += round(regeneration_rate * delta)
	
	# Caps health at the maximum limit even if it exceeds during regeneration.
	if current_health > max_health:
		current_health = max_health
	
	emit_signal("health_changed", current_health)

## Processes health regeneration every frame.
func _process(delta: float) -> void:
	regenerate_health(delta)
