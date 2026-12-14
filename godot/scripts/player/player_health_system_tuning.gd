extends Node3D

## Player Health System Tuning Script

# Signals
signal health_changed(new_health: int)

# Exported Variables
@export var max_health: int = 100
@export var regen_rate: float = 1.0
@export var damage_reduction: float = 0.1

# Internal Variables
var current_health: int = 0
var regen_timer: Timer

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

func take_damage(amount: int) -> void:
	var actual_damage = amount * (1 - damage_reduction)
	actual_damage = clamp(actual_damage, 0, current_health)
	current_health -= actual_damage
	emit_signal("health_changed", current_health)
	
	if current_health <= 0:
		die()

func heal(amount: int) -> void:
	current_health += amount
	current_health = min(current_health, max_health)
	emit_signal("health_changed", current_health)

func die() -> void:
	print("Player died!")
	# Add death logic here

func _on_regen_timer_timeout() -> void:
	if current_health < max_health:
		heal(1)
