extends Node3D
## KINETIC Range Challenge Scoring System
## Calculates scores based on time, accuracy, and distance.
## Exports score multipliers for customization.

@export var time_multiplier: float = 1.0
@export var accuracy_multiplier: float = 1.0
@export var distance_multiplier: float = 1.0

signal scored(score: int)

var _start_time: double = 0.0
var _shots_fired: int = 0
var _hits: int = 0
var _total_distance: float = 0.0

func _ready() -> void:
	if "RangeChallengeScoring" in get_tree().get_groups():
		var existing_node = get_tree().get_first_node_in_group("RangeChallengeScoring")
		existing_node.queue_free()
	add_to_group("RangeChallengeScoring")

func start_challenge() -> void:
	_start_time = get_tree().time_scale * get_tree().current_frame.time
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
	var time_factor = 1.0 - (get_tree().time_scale * get_tree().current_frame.time - _start_time) * time_multiplier
	var accuracy_factor = (_hits / max(_shots_fired, 1)) * accuracy_multiplier
	var distance_factor = (_total_distance > 0 ? 1.0 / _total_distance : 0.0) * distance_multiplier

	return round((time_factor + accuracy_factor + distance_factor) * 100)
