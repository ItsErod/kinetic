extends Node3D
## KINETIC Range Challenge Scoring System
## Calculates scores based on time, accuracy, and distance.
## Exports score multipliers for customization. Each factor is 0..1 times its multiplier, so a multiplier of 0
## removes that factor. The time factor runs from 1 at the start down to 0 at the bronze time (Tuning.RANGE_BRONZE_MS).

const Tuning = preload("res://scripts/tuning.gd")

@export var time_multiplier: float = 1.0
@export var accuracy_multiplier: float = 1.0
@export var distance_multiplier: float = 1.0

signal scored(score: int)

var _start_time: float = 0.0
var _shots_fired: int = 0
var _hits: int = 0
var _total_distance: float = 0.0

func _init() -> void:
	# Joined here, not only in _ready, so the node is findable as soon as it enters the tree.
	add_to_group("RangeChallengeScoring")


func _ready() -> void:
	for other in get_tree().get_nodes_in_group("RangeChallengeScoring"):
		if other != self and other.is_inside_tree() and not other.is_queued_for_deletion():
			other.queue_free()

func start_challenge() -> void:
	_start_time = Time.get_ticks_msec() / 1000.0
	_shots_fired = 0
	_hits = 0
	_total_distance = 0.0
	emit_signal("scored", calculate_score())

func shot_fired(distance: float) -> void:
	_shots_fired += 1
	_total_distance += distance
	emit_signal("scored", calculate_score())

func hit_recorded() -> void:
	_hits += 1
	emit_signal("scored", calculate_score())

func calculate_score() -> int:
	var elapsed: float = Time.get_ticks_msec() / 1000.0 - _start_time
	var window: float = maxf(float(Tuning.RANGE_BRONZE_MS) / 1000.0, 0.001)
	var time_factor: float = clampf(1.0 - elapsed / window, 0.0, 1.0) * time_multiplier
	var accuracy_factor: float = (float(_hits) / float(maxi(_shots_fired, 1))) * accuracy_multiplier
	var distance_factor: float = (1.0 / _total_distance if _total_distance > 0.0 else 0.0) * distance_multiplier

	return roundi((time_factor + accuracy_factor + distance_factor) * 100.0)
