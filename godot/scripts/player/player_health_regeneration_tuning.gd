## Attach as a child of the player CharacterBody3D (group "player").

class_name PlayerHealthRegenerationTuning
extends Node

@export var regen_rate: float = 5.0
@export var regen_delay: float = 3.0
@export var min_health: int = 0
@export var max_health: int = 100

var _last_damage_time: float = -100.0
var _enabled: bool = true

func _ready() -> void:
	add_to_group("player_health_regen")

func _process(delta: float) -> void:
	if not _enabled:
		return
	var player := get_parent()
	if player == null:
		return
	if not ("health" in player):
		return
	var health: int = int(player.health)
	if health <= min_health or health >= max_health:
		return
	var time_since_damage: float = Time.get_ticks_msec() / 1000.0 - _last_damage_time
	if time_since_damage < regen_delay:
		return
	var new_health: int = int(health + regen_rate * delta)
	if new_health > max_health:
		new_health = max_health
	player.health = new_health

func take_damage(amount: int) -> void:
	_last_damage_time = Time.get_ticks_msec() / 1000.0

func set_enabled(value: bool) -> void:
	_enabled = value

func get_enabled() -> bool:
	return _enabled
