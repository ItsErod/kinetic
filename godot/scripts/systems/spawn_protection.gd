class_name SpawnProtection
extends Node
## Tracks spawn protection without keeping freed bodies alive.

signal protection_started(body: Node)
signal protection_ended(body: Node)

var _protected_bodies: Dictionary = {}


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func protect(body: Node, seconds: float = 2.0) -> void:
	if not is_instance_valid(body) or body.is_queued_for_deletion():
		return
	if seconds <= 0.0 or not is_finite(seconds):
		break_protection(body)
		return
	# Reapplying protection replaces the deadline, so old durations cannot end it.
	_protected_bodies[body.get_instance_id()] = {
		"body": weakref(body),
		"expires_at": Time.get_ticks_msec() + seconds * 1000.0,
	}
	body.set_meta(&"spawn_protected", true)
	protection_started.emit(body)


func is_protected(body: Node) -> bool:
	if not is_instance_valid(body):
		return false
	var body_id := body.get_instance_id()
	if not _protected_bodies.has(body_id):
		return false
	var entry: Dictionary = _protected_bodies[body_id]
	if body.is_queued_for_deletion() or Time.get_ticks_msec() >= entry["expires_at"]:
		_end_protection(body_id)
		return false
	return true


func break_protection(body: Node) -> void:
	if is_instance_valid(body):
		_end_protection(body.get_instance_id())


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	for body_id in _protected_bodies.keys():
		# Signal listeners may have removed another entry during this iteration.
		if not _protected_bodies.has(body_id):
			continue
		var entry: Dictionary = _protected_bodies[body_id]
		var body_ref: WeakRef = entry["body"]
		var body: Node = body_ref.get_ref() as Node
		if not is_instance_valid(body):
			_protected_bodies.erase(body_id)
		elif body.is_queued_for_deletion() or now >= entry["expires_at"]:
			_end_protection(body_id)


func _end_protection(body_id: int) -> void:
	if not _protected_bodies.has(body_id):
		return
	var entry: Dictionary = _protected_bodies[body_id]
	_protected_bodies.erase(body_id)
	var body_ref: WeakRef = entry["body"]
	var body: Node = body_ref.get_ref() as Node
	if is_instance_valid(body):
		body.remove_meta(&"spawn_protected")
		protection_ended.emit(body)


func _exit_tree() -> void:
	for body_id in _protected_bodies.keys():
		_end_protection(body_id)
