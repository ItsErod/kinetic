## Sets up a scene with a directional light and sky color.
extends Node3D

## Holds the color value for the sky.
@export var sky_colour: Color = Color(0.06, 0.07, 0.09)

## Creates a new DirectionalLight3D node.
@onready var directional_light := DirectionalLight3D.new()

## Initializes the scene by adding the directional light and setting its properties.
func _ready() -> void:
	add_child(directional_light)
	
	# Set initial properties for the directional light
	directional_light.light_energy = 0.9
	directional_light.light_color = Color(0.78, 0.82, 0.88)
	directional_light.shadow_enabled = true
	directional_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	directional_light.shadow_blur = 1.2
	directional_light.light_volumetric_fog_energy = 1.5
	directional_light.shadow_normal_bias = 0.5
	directional_light.rotation_degrees = Vector3(-60, 30, 0)
	
	# Set the sky colour
	set_sky_colour(sky_colour)

## Adjusts the overcast effect by changing light energy and shadow blur.
func set_overcast(amount: float) -> void:
	if amount < 0.0 or amount > 1.0:
		return
	
	# Adjust light energy and shadow blur based on overcast amount
	var new_energy = lerp(0.9, 0.5, amount)
	var new_blur = lerp(3.0, 6.0, amount)
	
	directional_light.light_energy = new_energy
	directional_light.shadow_blur = new_blur

## Changes the sky color in the environment.
func set_sky_colour(colour: Color) -> void:
	var world_environment := get_tree().get_first_node_in_group("WorldEnvironment")
	if world_environment != null and world_environment.has_method("background_set_skybox_override"):
		world_environment.background_set_skybox_override(null)
		world_environment.background_set_sky_color_override(true, colour)
