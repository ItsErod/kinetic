extends Node3D

## Manages bot navigation settings including pathfinding speed, obstacle avoidance, and patrol radius.

@export var pathfinding_speed: float = 1.0 ## Speed of the pathfinding algorithm.
@export var obstacle_avoidance: float = 5.0 ## How aggressively bots avoid obstacles.
@export var patrol_radius: float = 10.0 ## Radius within which bots patrol randomly.

func _ready() -> void:
	# Ensure that the necessary input actions are registered.
	input_setup()

func input_setup() -> void:
	# Register any additional input actions needed for navigation tuning if required.
	pass

func apply_settings(nav_agent: NavigationAgent3D) -> void:
	if nav_agent == null:
		return
	
	nav_agent.speed = pathfinding_speed
	nav_agent.avoidance_enabled = true
	nav_agent.radius = obstacle_avoidance
