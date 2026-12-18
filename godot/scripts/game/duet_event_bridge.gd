extends Node
## KINETIC event bridge: turns hits and deaths on damageable things into the shared game event signals, so
## stats_tracker, mode_tdm and the HUD hear about them without knowing range_bot.gd or health_component.gd.
## Wiring: PARTS entry "res://scripts/game/duet_event_bridge.gd" (or a child of main). It joins groups
## "game_events" (it is an emitter) and "duet_event_bridge".
## Sources, picked up when they appear:
##   group "range_bots":  damaged(bot, amount, hit_pos, headshot, health_left), died(bot, headshot)
##   group "damageable":  any child with damaged(amount, source, hit_pos, headshot) and died(source)
##                        (the health_component.gd shape); the parent is the victim
## Emits (02-architecture.md signal table): shot_hit(shooter, target, headshot) and kill(killer, victim, headshot).
## A range bot hit has no shooter, so the shooter and killer are null, which means the local player.

signal shot_hit(shooter: Node, target: Node, headshot: bool)
signal kill(killer: Node, victim: Node, headshot: bool)

## Emit shot_hit for every hit. Turn off once the gun emits shot_hit itself, so hits are not counted twice.
@export var emit_shot_hit := true
@export var emit_kill := true

var _watched: Dictionary = {}     # source Object -> victim Node
var _last_source: Dictionary = {} # victim -> [source Node or null, headshot]


func _init() -> void:
	add_to_group("game_events")
	add_to_group("duet_event_bridge")


func _ready() -> void:
	scan()
	get_tree().node_added.connect(_on_node_added)


## Connects to every range bot and health component present now. Safe to call again.
func scan() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("range_bots"):
		watch(n)
	for n in get_tree().get_nodes_in_group("damageable"):
		if n.is_in_group("range_bots"):
			continue
		for c in n.get_children():
			watch(c)


## Starts listening to one source. Returns true when it has signals the bridge understands.
func watch(source: Node) -> bool:
	if source == null or _watched.has(source):
		return _watched.has(source)
	var dmg := _arg_count(source, "damaged")
	var died := _arg_count(source, "died")
	if dmg == 5 and died == 2:
		source.connect("damaged", _on_bot_damaged)
		source.connect("died", _on_bot_died)
		_watched[source] = source
	elif dmg == 4 and died == 1 and source.get_parent() != null:
		var victim := source.get_parent()
		source.connect("damaged", _on_health_damaged.bind(victim))
		source.connect("died", _on_health_died.bind(victim))
		_watched[source] = victim
	else:
		return false
	source.tree_exiting.connect(_forget.bind(source), CONNECT_ONE_SHOT)
	return true


func watched_count() -> int:
	return _watched.size()


static func _arg_count(obj: Object, sig: String) -> int:
	if not obj.has_signal(sig):
		return -1
	for s in obj.get_signal_list():
		if s["name"] == sig:
			return (s["args"] as Array).size()
	return -1


func _on_bot_damaged(bot: Node, _amount: float, _hit_pos: Vector3, headshot: bool, _left: float) -> void:
	_last_source[bot] = [null, headshot]
	if emit_shot_hit:
		shot_hit.emit(null, bot, headshot)


func _on_bot_died(bot: Node, headshot: bool) -> void:
	_last_source.erase(bot)
	if emit_kill:
		kill.emit(null, bot, headshot)


func _on_health_damaged(_amount: float, source: Node, _hit_pos: Vector3, headshot: bool, victim: Node) -> void:
	_last_source[victim] = [source, headshot]
	if emit_shot_hit:
		shot_hit.emit(source, victim, headshot)


func _on_health_died(source: Node, victim: Node) -> void:
	var headshot := false
	if _last_source.has(victim):
		var last: Array = _last_source[victim]
		headshot = bool(last[1])
		if source == null and last[0] != null and is_instance_valid(last[0]):
			source = last[0]
	_last_source.erase(victim)
	if emit_kill:
		kill.emit(source, victim, headshot)


func _forget(source: Node) -> void:
	var victim: Variant = _watched.get(source)
	_watched.erase(source)
	if victim != null:
		_last_source.erase(victim)


func _on_node_added(n: Node) -> void:
	# Groups are often joined in _init or _ready, so check once the node is set up.
	_check_new.call_deferred(n)


func _check_new(n: Node) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	if n.is_in_group("range_bots"):
		watch(n)
	elif n.get_parent() != null and n.get_parent().is_in_group("damageable"):
		watch(n)
	elif n.is_in_group("damageable"):
		for c in n.get_children():
			watch(c)
