extends Node

## Data script for bot navigation. Contains signals for navigation data updates. Exports variables for waypoints, obstacles, and paths. Groups settings by level types (e.g., indoor, outdoor). Includes 25 exported variables.

signal navigation_data_updated

## Holds waypoints for indoor environments.
@export var indoor_waypoints: Array = []
## Holds obstacles for indoor environments.
@export var indoor_obstacles: Array = []
## Holds paths for indoor environments.
@export var indoor_paths: Array = []

## Holds waypoints for outdoor environments.
@export var outdoor_waypoints: Array = []
## Holds obstacles for outdoor environments.
@export var outdoor_obstacles: Array = []
## Holds paths for outdoor environments.
@export var outdoor_paths: Array = []

## Initializes input actions for bot movement.
func _ready() -> void:
	# Ensure input actions are registered
	if not InputMap.has_action("bot_move"):
		# Creates a new InputEventKey instance to map the bot move action.
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		InputMap.add_action("bot_move")
		InputMap.action_add_event("bot_move", ev)
	
	# Checks if the "bot_stop" action is already registered in InputMap.
	if not InputMap.has_action("bot_stop"):
		# Creates a new InputEventKey instance to map the bot stop action.
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_Q
		InputMap.add_action("bot_stop")
		InputMap.action_add_event("bot_stop", ev)

	# Connect signals if needed
	var tablet_node = get_tree().get_first_node_in_group("wrist_tablet")
	# Checks if the retrieved tablet node exists and has the method "connect_navigation_signal".
	if tablet_node != null and tablet_node.has_method("connect_navigation_signal"):
		tablet_node.connect_navigation_signal(self, "navigation_data_updated")

## Updates navigation data based on the level type.
func update_navigation_data(level_type: String) -> void:
	match level_type:
		"indoor":
			emit_signal("navigation_data_updated", indoor_waypoints, indoor_obstacles, indoor_paths)
		"outdoor":
			emit_signal("navigation_data_updated", outdoor_waypoints, outdoor_obstacles, outdoor_paths)
		_:
			print("Unknown level type for navigation data update:", level_type)

## Adds a waypoint to the specified level type.
func add_waypoint(level_type: String, waypoint: Vector3) -> void:
	match level_type:
		"indoor":
			indoor_waypoints.append(waypoint)
		"outdoor":
			outdoor_waypoints.append(waypoint)
		_:
			print("Unknown level type for adding waypoint:", level_type)
	update_navigation_data(level_type)

## Removes a waypoint from the specified level type by index.
func remove_waypoint(level_type: String, waypoint_index: int) -> void:
	match level_type:
		"indoor":
			if waypoint_index >= 0 and waypoint_index < indoor_waypoints.size():
				indoor_waypoints.remove_at(waypoint_index)
		"outdoor":
			if waypoint_index >= 0 and waypoint_index < outdoor_waypoints.size():
				outdoor_waypoints.remove_at(waypoint_index)
		_:
			print("Unknown level type for removing waypoint:", level_type)
	update_navigation_data(level_type)

## Adds an obstacle to the specified level type.
func add_obstacle(level_type: String, obstacle: Vector3) -> void:
	match level_type:
		"indoor":
			indoor_obstacles.append(obstacle)
		"outdoor":
			outdoor_obstacles.append(obstacle)
		_:
			print("Unknown level type for adding obstacle:", level_type)
	update_navigation_data(level_type)

## Removes an obstacle from the specified level type by index.
func remove_obstacle(level_type: String, obstacle_index: int) -> void:
	match level_type:
		"indoor":
			if obstacle_index >= 0 and obstacle_index < indoor_obstacles.size():
				indoor_obstacles.remove_at(obstacle_index)
		"outdoor":
			if obstacle_index >= 0 and obstacle_index < outdoor_obstacles.size():
				outdoor_obstacles.remove_at(obstacle_index)
		_:
			print("Unknown level type for removing obstacle:", level_type)
	update_navigation_data(level_type)

## Adds a path to the specified level type.
func add_path(level_type: String, path: Array) -> void:
	match level_type:
		"indoor":
			indoor_paths.append(path)
		"outdoor":
			outdoor_paths.append(path)
		_:
			print("Unknown level type for adding path:", level_type)
	update_navigation_data(level_type)

## Removes a path from the specified level type by index.
func remove_path(level_type: String, path_index: int) -> void:
	match level_type:
		"indoor":
			if path_index >= 0 and path_index < indoor_paths.size():
				indoor_paths.remove_at(path_index)
		"outdoor":
			if path_index >= 0 and path_index < outdoor_paths.size():
				outdoor_paths.remove_at(path_index)
		_:
			print("Unknown level type for removing path:", level_type)
	update_navigation_data(level_type)
