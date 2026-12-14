class_name PowerSwitch
extends Area3D

signal power_off
signal power_on

@export var zone: NodePath
@export_range(0.0, 3600.0, 0.1, "or_greater") var outage_seconds: float = 20.0
@export_range(0.0, 3600.0, 0.1, "or_greater") var cooldown: float = 5.0

var _busy: bool = false
var _affected_lights: Array[Node3D] = []


func _ready() -> void:
	add_to_group("power_switch")


func interact() -> void:
	if _busy or not is_inside_tree():
		return
	_start_power_cycle()


func _start_power_cycle() -> void:
	var tree := get_tree()
	if tree == null:
		return
	_busy = true
	_affected_lights.clear()
	var zone_node: Node = null
	if not zone.is_empty():
		zone_node = get_node_or_null(zone)
	if is_instance_valid(zone_node):
		for candidate in tree.get_nodes_in_group("zone_lights"):
			if not is_instance_valid(candidate) or not candidate is Node3D:
				continue
			if candidate != zone_node and not zone_node.is_ancestor_of(candidate):
				continue
			if candidate.has_method("set_visible"):
				_affected_lights.append(candidate)
				candidate.call("set_visible", false)
	var outage_timer := tree.create_timer(maxf(outage_seconds, 0.0))
	power_off.emit()
	await outage_timer.timeout
	if not is_inside_tree():
		return
	_restore_lights()
	var cooldown_timer := tree.create_timer(maxf(cooldown, 0.0))
	power_on.emit()
	await cooldown_timer.timeout
	_busy = false


func _restore_lights() -> void:
	for light in _affected_lights:
		if is_instance_valid(light) and light.has_method("set_visible"):
			light.call("set_visible", true)
	_affected_lights.clear()


func _exit_tree() -> void:
	_restore_lights()
