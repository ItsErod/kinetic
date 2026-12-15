extends Node3D

## Player Health System Tuning Script

# Signals
## Emitted when the player's health changes.
signal health_changed(new_health: int)

# Exported Variables
## Maximum health points the player can have.
@export var max_health: int = 100
## Rate at which health regenerates per second.
@export var regen_rate: float = 1.0
## Percentage of damage reduction applied to incoming damage.
@export var damage_reduction: float = 0.1

# Internal Variables
## Current health points of the player.
var current_health: int = 0
## Timer used for health regeneration.
var regen_timer: Timer

## Initializes the player's health and sets up the regeneration timer.
func _ready() -> void:
	# Initialize health
	current_health = max_health
	
	# Setup regen timer
	regen_timer = Timer.new()
	regen_timer.wait_time = 1.0 / regen_rate
	regen_timer.one_shot = false
	add_child(regen_timer)
	
	# Connect signals
	if has_method("_on_regen_timer_timeout"):
		regen_timer.timeout.connect(_on_regen_timer_timeout)
	
	# Start regen timer
	regen_timer.start()

## Reduces the player's health by a given amount after applying damage reduction.
func take_damage(amount: int) -> void:
	var actual_damage = amount * (1 - damage_reduction)
	actual_damage = clamp(actual_damage, 0, current_health)
	current_health -= actual_damage
	emit_signal("health_changed", current_health)
	
	if current_health <= 0:
		die()

## Increases the player's health by a given amount without exceeding maximum health.
func heal(amount: int) -> void:
	current_health += amount
	current_health = min(current_health, max_health)
	emit_signal("health_changed", current_health)

## Handles the player's death, currently just prints a message.
func die() -> void:
	print("Player died!")
	# Add death logic here

## Called when the regeneration timer times out, triggers health regeneration.
func _on_regen_timer_timeout() -> void:
	if current_health < max_health:
		heal(1)
