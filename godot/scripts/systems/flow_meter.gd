## Child of a Node3D; auto-joins group "flow_meter".
extends Node

signal flow_changed(value: float)
signal flow_tier_changed(tier: int)
signal chain_updated(count: int)

const DECAY_RATE: float = 0.12
const DECAY_DELAY: float = 1.2
const CHAIN_WINDOW: float = 1.2
const EMIT_THRESHOLD: float = 0.02
const TIER_1: float = 0.25
const TIER_2: float = 0.5
const TIER_3: float = 0.75
const HARD_LAND_SPEED: float = 12.0
const SLIDE_GAIN: float = 0.15
const WALL_RUN_GAIN: float = 0.2
const WALL_RUN_END_GAIN: float = 0.05
const MANTLE_GAIN: float = 0.15
const VAULT_GAIN: float = 0.2
const JUMP_GAIN: float = 0.04
const SOFT_LAND_GAIN: float = 0.05
const HARD_LAND_PENALTY: float = 0.3
const RESCAN_INTERVAL: float = 1.0

var flow: float = 0.0
var chain_count: int = 0
var _last_event_time: float = -1.0
var _last_emit: float = 0.0
var _last_tier: int = 0
var _connected: Array[Node] = []
var _rescan_timer: float = 0.0

func _ready() -> void:
	add_to_group("flow_meter")
	_rescan_timer = 0.0
	_rescan()
	_last_tier = _tier_for(flow)
	emit_signal("flow_tier_changed", _last_tier)
	emit_signal("chain_updated", chain_count)

func _process(delta: float) -> void:
	_rescan_timer += delta
	if _rescan_timer >= RESCAN_INTERVAL:
		_rescan_timer = 0.0
		_rescan()
	_decay(delta)

func _rescan() -> void:
	for node: Node in get_tree().get_nodes_in_group("game_events"):
		if node in _connected:
			continue
		_connected.append(node)
		_connect_signals(node)

func _connect_signals(node: Node) -> void:
	_bind(node, "slide_started", _on_slide_started)
	_bind(node, "wall_run_started", _on_wall_run_started)
	_bind(node, "wall_run_ended", _on_wall_run_ended)
	_bind(node, "mantle_started", _on_mantle_started)
	_bind(node, "vault_started", _on_vault_started)
	_bind(node, "jumped", _on_jumped)
	_bind(node, "landed", _on_landed)

func _bind(node: Node, sig: String, method: Callable) -> void:
	if node.has_signal(sig) and not node.is_connected(sig, method):
		node.connect(sig, method)

func _on_slide_started() -> void:
	_apply(SLIDE_GAIN)

func _on_wall_run_started() -> void:
	_apply(WALL_RUN_GAIN)

func _on_wall_run_ended() -> void:
	_apply(WALL_RUN_END_GAIN)

func _on_mantle_started() -> void:
	_apply(MANTLE_GAIN)

func _on_vault_started() -> void:
	_apply(VAULT_GAIN)

func _on_jumped() -> void:
	_apply(JUMP_GAIN)

func _on_landed(impact_speed: float = 0.0) -> void:
	if impact_speed < HARD_LAND_SPEED:
		_apply(SOFT_LAND_GAIN)
	else:
		_apply(-HARD_LAND_PENALTY)

func _apply(delta_flow: float) -> void:
	var before: float = flow
	flow = clampf(flow + delta_flow, 0.0, 1.0)
	if absf(flow - before) < 0.0001:
		return
	_last_event_time = Time.get_ticks_msec() / 1000.0
	chain_count += 1
	emit_signal("chain_updated", chain_count)
	_emit_if_needed(before)

func _decay(delta: float) -> void:
	if _last_event_time < 0.0:
		return
	var since: float = Time.get_ticks_msec() / 1000.0 - _last_event_time
	if since < DECAY_DELAY:
		return
	var before: float = flow
	flow = maxf(0.0, flow - DECAY_RATE * delta)
	if absf(flow - before) < 0.0001:
		return
	_emit_if_needed(before)

func _emit_if_needed(before: float) -> void:
	if absf(flow - _last_emit) >= EMIT_THRESHOLD:
		_last_emit = flow
		emit_signal("flow_changed", flow)
	var tier: int = _tier_for(flow)
	if tier != _last_tier:
		_last_tier = tier
		emit_signal("flow_tier_changed", tier)

func _tier_for(v: float) -> int:
	if v > TIER_3:
		return 3
	if v > TIER_2:
		return 2
	if v > TIER_1:
		return 1
	return 0

func get_flow() -> float:
	return flow

func reset() -> void:
	flow = 0.0
	chain_count = 0
	_last_event_time = -1.0
	_last_emit = 0.0
	_last_tier = 0
	emit_signal("flow_changed", flow)
	emit_signal("flow_tier_changed", _last_tier)
	emit_signal("chain_updated", chain_count)
