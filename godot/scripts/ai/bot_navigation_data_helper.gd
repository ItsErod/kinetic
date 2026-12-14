extends Node3D

## Helper script for managing bot navigation data.
## Contains signals for data updates, exported vars for navigation data,
## and groups for different navigation data scenarios.

signal navigation_data_updated(data: Dictionary)

@export var default_navigation_data: Dictionary = {
	"speed": 5.0,
	"obstacle_avoidance": true,
	"pathfinding_enabled": true
}

var current_navigation_data: Dictionary = {}

func _ready() -> void:
	current_navigation_data = default_navigation_data.duplicate(true)
	emit_signal("navigation_data_updated", current_navigation_data)

func update_navigation_data(new_data: Dictionary) -> void:
	if new_data.is_empty():
		return
	
	for key in new_data.keys():
		if key in current_navigation_data:
			current_navigation_data[key] = new_data[key]
	
	emit_signal("navigation_data_updated", current_navigation_data)

func reset_navigation_data() -> void:
	current_navigation_data = default_navigation_data.duplicate(true)
	emit_signal("navigation_data_updated", current_navigation_data)
