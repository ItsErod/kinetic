extends Node

## RangeChallengeScoring class to handle scoring for range challenge.
## Contains exported variables for score multipliers for time, accuracy, and hits.

@export var time_multiplier: float = 0.5
## Multiplier for scoring based on accuracy percentage.
@export var accuracy_multiplier: float = 2.0
## Multiplier for scoring based on number of hits.
@export var hits_multiplier: float = 10.0

func _ready() -> void:
	pass

## Function to calculate the total score based on time, accuracy, and hits.
func calculate_score(time_taken: float, accuracy_percentage: float, hits: int) -> int:
	var time_score: int = max(0, round((1 / time_taken) * time_multiplier))
	var accuracy_score: int = round(accuracy_percentage * accuracy_multiplier)
	var hits_score: int = hits * hits_multiplier
	
	return time_score + accuracy_score + hits_score
