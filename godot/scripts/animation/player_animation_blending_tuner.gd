extends Node3D

## Player Animation Blending Tuner
## Adjusts animation blending parameters for the player.

signal walk_blend_changed(value: float)
## Emitted when the run blend weight changes.
signal run_blend_changed(value: float)
## Emitted when the crouch blend weight changes.
signal crouch_blend_changed(value: float)

## Holds the blend weight for walking animations.
@export var walk_blend_weight: float = 1.0
## Holds the blend weight for running animations.
@export var run_blend_weight: float = 1.0
## Holds the blend weight for crouching animations.
@export var crouch_blend_weight: float = 1.0

## Initializes signal connections and sets up handlers.
func _ready() -> void:
	# Connect signals to their respective handlers
	walk_blend_changed.connect(_on_walk_blend_changed)
	run_blend_changed.connect(_on_run_blend_changed)
	crouch_blend_changed.connect(_on_crouch_blend_changed)

## Handles updates to the walk blend weight.
func _on_walk_blend_changed(value: float) -> void:
	walk_blend_weight = value
	print("Walk blend weight updated to: ", value)

## Handles updates to the run blend weight.
func _on_run_blend_changed(value: float) -> void:
	run_blend_weight = value
	print("Run blend weight updated to: ", value)

## Handles updates to the crouch blend weight.
func _on_crouch_blend_changed(value: float) -> void:
	crouch_blend_weight = value
	print("Crouch blend weight updated to: ", value)
