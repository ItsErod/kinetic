extends Resource

## RangeChallengeData represents a single range challenge with various attributes.
class_name RangeChallengeData

# Name of the challenge
@export var name: String = ""

# Description of the challenge
@export var description: String = ""

# Target time for completing the challenge in seconds
@export var target_time: float = 60.0

# Difficulty level of the challenge (e.g., Easy, Medium, Hard)
@export var difficulty_level: String = "Medium"

func _init() -> void:
	pass
