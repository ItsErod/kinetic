extends Node3D
## KINETIC Range Challenge Scoring System
## Calculates scores based on time, accuracy, and distance.
## Exports score multipliers for customization.

@export var time_multiplier: float = 1.0
@export var accuracy_multiplier: float = 1.0
@export var distance_multiplier: float = 1.0

signal scored(score: int)

var _start_time: float = 0.0
var _shots_fired: int = 0
var _hits: int = 0
var _total_distance: float = 0.0

func _ready() -> void:
	var existing_node = get_tree().get_first_node_in_group("RangeChallengeScoring")
	if existing_node != null and existing_node != self:
		existing_node.queue_free()
	add_to_group("RangeChallengeScoring")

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
	var time_factor = 1.0 - (Time.get_ticks_msec() / 1000.0 - _start_time) * time_multiplier
	var accuracy_factor = (float(_hits) / float(max(_shots_fired, 1))) * accuracy_multiplier
	var distance_factor = (1.0 / _total_distance if _total_distance > 0.0 else 0.0) * distance_multiplier

	return roundi((time_factor + accuracy_factor + distance_factor) * 100.0)
