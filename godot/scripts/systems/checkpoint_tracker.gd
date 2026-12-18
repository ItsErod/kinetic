## Autoload or child node; group checkpoint_tracker.
class_name CheckpointTracker
extends Node

signal gate_passed(index: int, split: float)
signal course_started
signal course_finished(total: float)
signal course_reset

@export var gate_radius: float = 3.0

var _gates: Array[Node3D] = []
var _next_index: int = 0
var _running: bool = false
var _start_time: float = 0.0
var _splits: Array[float] = []
var _best: float = INF
var _cfg_path: String = "user://m5_course_times.cfg"

func _ready() -> void:
	add_to_group("checkpoint_tracker")
	_load_best()
	_collect_gates()

func _collect_gates() -> void:
	_gates.clear()
	var nodes: Array[Node] = get_tree().get_nodes_in_group("course_gate")
	for n in nodes:
		if n is Node3D:
			_gates.append(n as Node3D)
	_gates.sort_custom(_sort_gates)

static func _sort_gates(a: Node3D, b: Node3D) -> bool:
	var oa: int = _order_of(a)
	var ob: int = _order_of(b)
	if oa != ob:
		return oa < ob
	return a.name < b.name

static func _order_of(n: Node3D) -> int:
	if n.has_meta("order"):
		return int(n.get_meta("order"))
	return 0

func start() -> void:
	_collect_gates()
	_next_index = 0
	_splits.clear()
	_start_time = Time.get_ticks_msec() / 1000.0
	_running = true
	course_started.emit()

func reset() -> void:
	_running = false
	_next_index = 0
	_splits.clear()
	course_reset.emit()

func get_splits() -> Array[float]:
	return _splits.duplicate()

func best_time() -> float:
	return _best

func _process(_delta: float) -> void:
	if not _running:
		return
	if _next_index >= _gates.size():
		return
	var player: Node = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	if not (player is Node3D):
		return
	var p: Node3D = player as Node3D
	var gate: Node3D = _gates[_next_index]
	if p.global_position.distance_to(gate.global_position) <= gate_radius:
		var now: float = Time.get_ticks_msec() / 1000.0
		var split: float = now - _start_time
		_splits.append(split)
		gate_passed.emit(_next_index, split)
		_next_index += 1
		if _next_index >= _gates.size():
			_running = false
			var total: float = now - _start_time
			if total < _best:
				_best = total
				_save_best()
			course_finished.emit(total)

func _load_best() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(_cfg_path) == OK:
		_best = cfg.get_value("course", "best", INF)

func _save_best() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("course", "best", _best)
	cfg.save(_cfg_path)
