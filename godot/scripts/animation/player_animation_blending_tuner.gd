extends Node3D

## Player Animation Blending Tuner
## Adjusts animation blending parameters for the player.

signal walk_blend_changed(value: float)
signal run_blend_changed(value: float)
signal crouch_blend_changed(value: float)

@export var walk_blend_weight: float = 1.0
@export var run_blend_weight: float = 1.0
@export var crouch_blend_weight: float = 1.0

func _ready() -> void:
	# Connect signals to their respective handlers
	walk_blend_changed.connect(_on_walk_blend_changed)
	run_blend_changed.connect(_on_run_blend_changed)
	crouch_blend_changed.connect(_on_crouch_blend_changed)

func _on_walk_blend_changed(value: float) -> void:
	walk_blend_weight = value
	print("Walk blend weight updated to: ", value)

func _on_run_blend_changed(value: float) -> void:
	run_blend_weight = value
	print("Run blend weight updated to: ", value)

func _on_crouch_blend_changed(value: float) -> void:
	crouch_blend_weight = value
	print("Crouch blend weight updated to: ", value)
