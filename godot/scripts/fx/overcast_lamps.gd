## This script manages a group of lamps with flickering effects.
extends Node3D

## Holds the mesh used for each lamp.
@export var lamp_mesh: MeshInstance3D
## Stores the shader material applied to each lamp.
@export var lamp_material: ShaderMaterial
## Defines the number of lamps to create.
@export var num_lamps: int = 10
## Controls how fast the lamps flicker.
@export var flicker_speed: float = 0.5
## Determines the intensity of the flickering effect.
@export var flicker_intensity: float = 0.1

## Random number generator for positioning and flickering.
@onready var random = RandomNumberGenerator.new()

## Initializes the scene by creating and positioning lamps.
func _ready() -> void:
	random.randomize()
	for i in range(num_lamps):
		var lamp = create_lamp()
		add_child(lamp)
		position_lamp(lamp)

## Creates a new lamp instance with its own mesh and material.
func create_lamp() -> MeshInstance3D:
	var lamp = MeshInstance3D.new()
	lamp.mesh = lamp_mesh.duplicate()
	lamp.material_override = lamp_material.duplicate()
	lamp.name = "Lamp_" + str(random.randi())
	return lamp

## Positions a given lamp randomly within a specified range.
func position_lamp(lamp: MeshInstance3D) -> void:
	var position = Vector3(
		random.randf_range(-10.0, 10.0),
		0.0,
		random.randf_range(-10.0, 10.0)
	)
	lamp.global_transform.origin = position
	lamp.group_add("overcast_lamps")

## Updates the lamps' flickering effect every frame.
func _process(delta: float) -> void:
	for lamp in get_tree().get_nodes_in_group("overcast_lamps"):
		if lamp is MeshInstance3D and lamp.material_override is ShaderMaterial:
			flicker_light(lamp.material_override, delta)

## Applies a flickering effect to a given lamp's material.
func flicker_light(material: ShaderMaterial, delta: float) -> void:
	var flicker_factor = random.randf_range(1.0 - flicker_intensity, 1.0 + flicker_intensity)
	material.set_shader_param("flicker", flicker_factor)
