## Child of the player CharacterBody3D (group "player").
extends Node

signal health_changed(new_value: float, max_value: float)
signal health_depleted()
signal health_recovered()

@export var max_health: float = 100.0
@export var regen_rate: float = 5.0
@export var regen_delay: float = 3.0

var current_health: float = 100.0
var _last_damage_time: float = -100.0
var _was_alive: bool = true

func _ready() -> void:
	add_to_group("player")
	current_health = max_health
	_was_alive = true
	health_changed.emit(current_health, max_health)

func _process(delta: float) -> void:
	if current_health <= 0.0:
		return
	var t := Time.get_ticks_msec() / 1000.0
	if t - _last_damage_time >= regen_delay:
		var before := current_health
		current_health = minf(current_health + regen_rate * delta, max_health)
		if current_health > before:
			health_changed.emit(current_health, max_health)
		if current_health >= max_health and before < max_health:
			health_recovered.emit()

func take_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	current_health = maxf(current_health - amount, 0.0)
	_last_damage_time = Time.get_ticks_msec() / 1000.0
	health_changed.emit(current_health, max_health)
	if current_health <= 0.0 and _was_alive:
		_was_alive = false
		health_depleted.emit()

func heal(amount: float) -> void:
	if amount <= 0.0:
		return
	current_health = minf(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)

func is_alive() -> bool:
	return current_health > 0.0

func get_health_fraction() -> float:
	if max_health <= 0.0:
		return 0.0
	return current_health / max_health
