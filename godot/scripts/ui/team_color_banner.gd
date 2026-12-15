## This script manages and displays banners for two teams in a 3D scene.
extends Node3D

## Holds the red banner instance.
@onready var banner_red := MeshInstance3D.new()
## Holds the blue banner instance.
@onready var banner_blue := MeshInstance3D.new()

## Defines the color for the red team.
const RED_COLOR := Color(1.0, 0.25, 0.2)
## Defines the color for the blue team.
const BLUE_COLOR := Color(0.25, 0.55, 1.0)

## Initializes the banners and sets up signal connections.
func _ready() -> void:
	# Create red banner
	banner_red.mesh = create_quad_mesh(Vector2(10, 1), Vector2(-5, -0.5))
	banner_red.modulate = RED_COLOR
	add_child(banner_red)
	
	# Create blue banner
	banner_blue.mesh = create_quad_mesh(Vector2(10, 1), Vector2(-5, -0.5))
	banner_blue.modulate = BLUE_COLOR
	add_child(banner_blue)
	
	# Hide both initially
	banner_red.visible = false
	banner_blue.visible = false
	
	# Find player node and connect signal if it exists
	var players = get_tree().get_nodes_in_group("player")
	for player in players:
		if player.has_method("_on_team_changed"):
			player.connect("_on_team_changed", Callable(_on_team_changed))

## Creates a quad mesh with specified size and position.
func create_quad_mesh(size: Vector2, position: Vector2) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var array := []
	
	# Vertices
	array.append(Vector3(position.x, position.y, 0)) # Bottom-left
	array.append(Vector3(position.x + size.x, position.y, 0)) # Bottom-right
	array.append(Vector3(position.x + size.x, position.y + size.y, 0)) # Top-right
	array.append(Vector3(position.x, position.y + size.y, 0)) # Top-left
	
	# UVs
	array.append(Vector2(0, 0))
	array.append(Vector2(1, 0))
	array.append(Vector2(1, 1))
	array.append(Vector2(0, 1))
	
	# Indices
	array.append(0)
	array.append(1)
	array.append(2)
	array.append(0)
	array.append(2)
	array.append(3)
	
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, [array])
	return mesh

## Handles team change events to show/hide the appropriate banner.
func _on_team_changed(team: String) -> void:
	banner_red.visible = team == "red"
	banner_blue.visible = team == "blue"
