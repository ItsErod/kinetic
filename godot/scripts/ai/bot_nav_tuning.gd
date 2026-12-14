extends Node3D
## KINETIC AI Bot Navigation Tuning
## Adjusts parameters like speed, pathfinding, and decision-making for bots.

@export var speed: float = 5.0 ## Speed of the bot movement.
@export var pathfinding_accuracy: float = 0.8 ## Accuracy of the pathfinding algorithm.
@export var decision_threshold: float = 0.3 ## Threshold for making decisions.

group = "ai"

func _ready() -> void:
	print("Bot Nav Tuning Ready")

## Function to apply the tuning settings to all bots in the scene.
func apply_tuning_to_bots() -> void:
	var bots = get_tree().get_nodes_in_group("bot")
	for bot in bots:
		if bot.has_method("_apply_nav_tuning"):
			bot._apply_nav_tuning(speed, pathfinding_accuracy, decision_threshold)

## Signal to notify when tuning has been updated.
signal tuning_updated()

## Connect the signal to any listeners that might need to react to changes.
func _on_tuning_updated() -> void:
	tuning_updated.emit()

## Method to update the tuning parameters.
func update_tuning(new_speed: float, new_pathfinding_accuracy: float, new_decision_threshold: float) -> void:
	speed = new_speed
	pathfinding_accuracy = new_pathfinding_accuracy
	decision_threshold = new_decision_threshold
	apply_tuning_to_bots()
	_on_tuning_updated()

## Save the current tuning settings to a config file.
func save_settings(file_path: String) -> void:
	var config = ConfigFile.new()
	config.set_value("NavigationTuning", "speed", speed)
	config.set_value("NavigationTuning", "pathfinding_accuracy", pathfinding_accuracy)
	config.set_value("NavigationTuning", "decision_threshold", decision_threshold)
	var err = FileAccess.open(file_path, FileAccess.WRITE).store_var(config)
	if err != OK:
		push_error("Failed to save navigation tuning settings to " + file_path)

## Load tuning settings from a config file.
func load_settings(file_path: String) -> void:
	var config = ConfigFile.new()
	var err = FileAccess.open(file_path, FileAccess.READ).get_var(config)
	if err != OK:
		push_error("Failed to load navigation tuning settings from " + file_path)
		return

	if config.has_section_key("NavigationTuning", "speed"):
		speed = config.get_value("NavigationTuning", "speed")
	if config.has_section_key("NavigationTuning", "pathfinding_accuracy"):
		pathfinding_accuracy = config.get_value("NavigationTuning", "pathfinding_accuracy")
	if config.has_section_key("NavigationTuning", "decision_threshold"):
		decision_threshold = config.get_value("NavigationTuning", "decision_threshold")

	apply_tuning_to_bots()
