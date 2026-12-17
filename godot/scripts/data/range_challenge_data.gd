extends Resource

## RangeChallengeData represents a single range challenge with various attributes.
class_name RangeChallengeData

# Name of the challenge
## Holds the name of the range challenge.
@export var name: String = ""

# Description of the challenge
## Contains the description of the range challenge.
@export var description: String = ""

# Target time for completing the challenge in seconds
## Stores the target completion time for the challenge in seconds.
@export var target_time: float = 60.0

# Difficulty level of the challenge (e.g., Easy, Medium, Hard)
## Represents the difficulty level of the challenge as a string.
@export var difficulty_level: String = "Medium"

func _init() -> void:
	pass
