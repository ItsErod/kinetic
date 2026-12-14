## Wire as a child of the entity (e.g. player or enemy) that should have health/armor.
class_name HealthComponent
extends Node

@export var max_health: float = 100.0
@export var max_armor: float = 50.0
@export var armor_absorb: float = 0.6
@export var regen_delay: float = 5.0
@export var regen_rate: float = 8.0

signal damaged(amount: float, source: Node, hit_pos: Vector3, headshot: bool)
signal healed(amount: float)
signal died(source: Node)
signal armor_broken

var health: float = 100.0
var armor: float = 50.0
var _dead: bool = false
var _last_damage_time: float = -100.0
var _regen_timer: float = 0.0

func _ready() -> void:
	health = max_health
	armor = max_armor
	_dead = false
	_last_damage_time = -100.0
	_regen_timer = 0.0
	if get_parent():
		get_parent().add_to_group("damageable")

func _process(delta: float) -> void:
	if _dead or health <= 0.0:
		return
	if health >= max_health:
		return
	_regen_timer += delta
	if _regen_timer >= regen_delay:
		health = minf(health + regen_rate * delta, max_health)
		_regen_timer = 0.0
		healed.emit(regen_rate * delta)

func take_damage(amount: float, source: Node = null, hit_pos: Vector3 = Vector3.ZERO, headshot: bool = false) -> void:
	if _dead or amount <= 0.0:
		return
	var remaining: float = amount
	if armor > 0.0:
		var absorbed: float = minf(armor, remaining * armor_absorb)
		armor -= absorbed
		remaining -= absorbed
		if armor <= 0.0:
			armor = 0.0
			armor_broken.emit()
	if remaining > 0.0:
		health -= remaining
		_last_damage_time = Time.get_ticks_msec() / 1000.0
		_regen_timer = 0.0
	damaged.emit(amount, source, hit_pos, headshot)
	_emit_to_damage_events("on_damage_event", [amount, source, hit_pos, headshot])
	if health <= 0.0:
		health = 0.0
		_dead = true
		died.emit(source)
		_emit_to_damage_events("on_death_event", [source])

func is_dead() -> bool:
	return _dead

func heal(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	var before: float = health
	health = minf(health + amount, max_health)
	var actual: float = health - before
	if actual > 0.0:
		healed.emit(actual)
		_emit_to_damage_events("on_heal_event", [actual])

func reset() -> void:
	health = max_health
	armor = max_armor
	_dead = false
	_last_damage_time = -100.0
	_regen_timer = 0.0

func _emit_to_damage_events(method: String, args: Array) -> void:
	var nodes: Array = get_tree().get_nodes_in_group("damage_events")
	for node in nodes:
		if node and node.has_method(method):
			node.callv(method, args)
