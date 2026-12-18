## Applies team-specific materials to nodes in the scene.
extends Node3D

## Holds the saturated red color for team representation.
@onready var red_color := Color(1.0, 0.25, 0.2) # Saturated red
## Holds the saturated blue color for team representation.
@onready var blue_color := Color(0.25, 0.55, 1.0) # Saturated blue

## Initializes the script by applying team materials.
func _ready() -> void:
	apply_team_materials()

## Applies emissive materials to nodes based on their team.
func apply_team_materials() -> void:
	# Get all nodes in the 'red_team' and 'blue_team' groups
	var red_nodes := get_tree().get_nodes_in_group("red_team")
	var blue_nodes := get_tree().get_nodes_in_group("blue_team")

	# Apply red emissive material to red team nodes
	for node in red_nodes:
		if node is MeshInstance3D:
			set_emissive_color(node, red_color)

	# Apply blue emissive material to blue team nodes
	for node in blue_nodes:
		if node is MeshInstance3D:
			set_emissive_color(node, blue_color)

## Changes the emissive color of a given mesh instance.
func set_emissive_color(mesh_instance: MeshInstance3D, color: Color) -> void:
	# Check if the mesh instance has a material override
	if "material_override" in mesh_instance:
		var material := mesh_instance.material_override.duplicate()
		material.albedo_color = color
		mesh_instance.material_override = material
