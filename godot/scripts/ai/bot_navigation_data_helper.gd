extends Node3D

## Helper script for managing bot navigation data.
## Contains signals for data updates, exported vars for navigation data,
## and groups for different navigation data scenarios.

signal navigation_data_updated(data: Dictionary)

## Default settings for bot navigation, including speed and obstacle avoidance.
@export var default_navigation_data: Dictionary = {
	"speed": 5.0,
	"obstacle_avoidance": true,
	"pathfinding_enabled": true
}

## Current settings for bot navigation, initialized with default values.
var current_navigation_data: Dictionary = {}

## Initializes the current navigation data with default values and emits an update signal.
func _ready() -> void:
	current_navigation_data = default_navigation_data.duplicate(true)
	emit_signal("navigation_data_updated", current_navigation_data)

## Updates the current navigation data with new values and emits an update signal if changes are made.
func update_navigation_data(new_data: Dictionary) -> void:
	# Checks if the new data dictionary is empty, skipping updates if so.
	if new_data.is_empty():
		return
	
	for key in new_data.keys():
		# Iterates over keys in the new data to update current settings selectively.
		if key in current_navigation_data:
			current_navigation_data[key] = new_data[key]
	
	emit_signal("navigation_data_updated", current_navigation_data)

## Resets the current navigation data to default values and emits an update signal.
func reset_navigation_data() -> void:
	current_navigation_data = default_navigation_data.duplicate(true)
	emit_signal("navigation_data_updated", current_navigation_data)
