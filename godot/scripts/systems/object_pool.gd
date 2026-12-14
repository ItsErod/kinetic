## Autoload or child node in group "object_pool".
class_name ObjectPool
extends Node

signal pool_exhausted(key: String)

var _pools: Dictionary = {}
var _pending: Array = []

func _ready() -> void:
	add_to_group("object_pool")

func register(key: String, factory: Callable, prewarm: int = 8) -> void:
	var entry: Dictionary = {
		"factory": factory,
		"soft_cap": prewarm,
		"active": {},
		"free": [],
		"total": 0,
	}
	_pools[key] = entry
	for i in range(prewarm):
		var node: Node = factory.call()
		if node == null:
			continue
		_pool_node(node)
		entry["free"].append(node)
		entry["total"] += 1

func acquire(key: String) -> Node:
	if not _pools.has(key):
		return null
	var entry: Dictionary = _pools[key]
	var node: Node = null
	if entry["free"].size() > 0:
		node = entry["free"].pop_back()
	else:
		if entry["total"] >= entry["soft_cap"]:
			pool_exhausted.emit(key)
		node = entry["factory"].call()
		if node == null:
			return null
		entry["total"] += 1
		_pool_node(node)
		entry["free"].append(node)
		node = entry["free"].pop_back()
	_unpool_node(node)
	entry["active"][node] = true
	return node

func release(node: Node) -> void:
	if node == null:
		return
	for key in _pools:
		var entry: Dictionary = _pools[key]
		if entry["active"].has(node):
			entry["active"].erase(node)
			_pool_node(node)
			entry["free"].append(node)
			return
	# Fallback: pool under first key if not tracked
	if _pools.size() > 0:
		var first_key: String = _pools.keys()[0]
		var entry: Dictionary = _pools[first_key]
		_pool_node(node)
		entry["free"].append(node)
		entry["total"] += 1

func release_after(node: Node, seconds: float) -> void:
	if node == null:
		return
	_pending.append({"node": node, "time": Time.get_ticks_msec() / 1000.0 + seconds})

func stats() -> Dictionary:
	var result: Dictionary = {}
	for key in _pools:
		var entry: Dictionary = _pools[key]
		result[key] = {
			"active": entry["active"].size(),
			"free": entry["free"].size(),
			"total": entry["total"],
			"soft_cap": entry["soft_cap"],
		}
	return result

func clear(key: String) -> void:
	if not _pools.has(key):
		return
	var entry: Dictionary = _pools[key]
	for node in entry["active"].keys():
		if is_instance_valid(node):
			node.queue_free()
	for node in entry["free"]:
		if is_instance_valid(node):
			node.queue_free()
	entry["active"].clear()
	entry["free"].clear()
	entry["total"] = 0

func _process(_delta: float) -> void:
	if _pending.is_empty():
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	var remaining: Array = []
	for item in _pending:
		if item["time"] <= now:
			release(item["node"])
		else:
			remaining.append(item)
	_pending = remaining

func _pool_node(node: Node) -> void:
	if node is CanvasItem:
		node.visible = false
	elif node is Node3D:
		node.visible = false
	node.process_mode = Node.PROCESS_MODE_DISABLED

func _unpool_node(node: Node) -> void:
	if node is CanvasItem:
		node.visible = true
	elif node is Node3D:
		node.visible = true
	node.process_mode = Node.PROCESS_MODE_INHERIT
	add_child(node)
