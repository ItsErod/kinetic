extends Node3D

## argus_glitch_event.gd - Handles Argus glitch events in the game.

@onready var practical_flicker_group = get_tree().get_nodes_in_group("practical_flicker")

## Called when the node is added to the scene tree; prints readiness message.
func _ready() -> void:
	print("Argus Glitch Event System ready.")

## Attempts to trigger a flicker effect on all relevant nodes.
func _try_flicker() -> void:
	if practical_flicker_group == []:
		return
	
	for flicker_node in practical_flicker_group:
		if flicker_node.has_method("trigger_flicker"):
			flicker_node.trigger_flicker()
