extends Node

## HealthSystem manages player health, including taking damage and regenerating health.
## Signals are emitted when health changes or damage is taken.

@export var max_health: int = 100
@export var damage_resistance: float = 0.5
@export var regeneration_rate: float = 1.0

signal health_changed(new_health: int)
signal damage_taken(amount: int)

var current_health: int

func _ready() -> void:
	current_health = max_health
	emit_signal("health_changed", current_health)

func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	
	var effective_damage = round(amount * damage_resistance)
	current_health -= effective_damage
	
	if current_health < 0:
		current_health = 0
	
	emit_signal("damage_taken", effective_damage)
	emit_signal("health_changed", current_health)

func regenerate_health(delta: float) -> void:
	if current_health >= max_health:
		return
	
	current_health += round(regeneration_rate * delta)
	
	if current_health > max_health:
		current_health = max_health
	
	emit_signal("health_changed", current_health)

func _process(delta: float) -> void:
	regenerate_health(delta)
