## A node that controls the glow intensity of a light and emits signals for lamp on/off events.
extends Node3D

## Holds the intensity level for the glow effect.
@export var glow_intensity: float = 1.0
## Emitted when the lamp is turned on.
signal lamp_on
## Emitted when the lamp is turned off.
signal lamp_off

## References the Light node attached to this Node3D.
@onready var light_node := $Light

## Initializes the node, setting up glow intensity and connecting signals.
func _ready() -> void:
	# Checks if the current object has a method named "set_glow_intensity" before proceeding.
	if not has_method("set_glow_intensity"):
		return
	
	set_glow_intensity(glow_intensity)
	
	# Retrieves all nodes in the scene tree that are part of the "hub_lamps" group.
	var hub_lamps = get_tree().get_nodes_in_group("hub_lamps")
	for lamp in hub_lamps:
		# Checks if the current lamp node has a method named "_on_lamp_on".
		if lamp.has_method("_on_lamp_on"):
			lamp._on_lamp_on.connect(_on_lamp_on)
		# Connects the "_on_lamp_on" signal from each lamp to the local "_on_lamp_on" function.
		if lamp.has_method("_on_lamp_off"):
			lamp._on_lamp_off.connect(_on_lamp_off)

## Updates the glow intensity of the light node.
func set_glow_intensity(intensity: float) -> void:
	# Ensures that the light_node is not null before attempting to modify its properties.
	if light_node != null:
		light_node.modulate.a = intensity

## Handles the lamp on event by emitting the signal and updating the glow intensity.
func _on_lamp_on() -> void:
	emit_signal("lamp_on")
	set_glow_intensity(glow_intensity)

## Handles the lamp off event by emitting the signal and setting the glow intensity to zero.
func _on_lamp_off() -> void:
	emit_signal("lamp_off")
	set_glow_intensity(0.0)
