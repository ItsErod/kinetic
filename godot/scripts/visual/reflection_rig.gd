## Child of the hub scene root (or any Node3D); builds ReflectionProbe nodes in code.
extends Node3D

const _BIG_SIZE := Vector3(124.0, 14.0, 124.0)
const _BIG_POS := Vector3(0.0, 6.0, 0.0)
const _ZONE_SIZE := Vector3(30.0, 10.0, 30.0)
const _ZONE_POS := [
	Vector3(-30.0, 5.0, -30.0),
	Vector3(30.0, 5.0, -30.0),
	Vector3(-30.0, 5.0, 30.0),
	Vector3(30.0, 5.0, 30.0),
]
const _RANGE_SIZE := Vector3(40.0, 8.0, 30.0)
const _RANGE_POS := Vector3(0.0, 3.0, 45.0)
const _FIRST_PERSON_LAYER := 2

@onready var _probes: Array[ReflectionProbe] = []

func _ready() -> void:
	add_to_group("reflection_probes")
	_build_probes()
	# Wait 3 frames after the scene builds, then trigger an update.
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	refresh()

func _build_probes() -> void:
	_add_probe(_BIG_POS, _BIG_SIZE, 0, 1.0)
	for p in _ZONE_POS:
		_add_probe(p, _ZONE_SIZE, 1, 1.0)
	_add_probe(_RANGE_POS, _RANGE_SIZE, 1, 1.0)

func _add_probe(pos: Vector3, size: Vector3, priority: int, intensity: float) -> void:
	var probe := ReflectionProbe.new()
	probe.position = pos
	probe.size = size
	probe.interior = true
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.intensity = intensity
	probe.max_distance = 200.0
	probe.cull_mask = ~((1 << _FIRST_PERSON_LAYER) - 1)
	add_child(probe)
	_probes.append(probe)

func refresh() -> void:
	for probe in _probes:
		if is_instance_valid(probe):
			probe.intensity = probe.intensity

func set_quality(level: int) -> void:
	# Atlas based, not per probe. Lower level = lower resolution.
	var res := 128
	if level <= 0:
		res = 64
	elif level == 1:
		res = 128
	elif level >= 2:
		res = 256
	for probe in _probes:
		if is_instance_valid(probe):
			probe.atlas_size = res
			probe.intensity = probe.intensity
