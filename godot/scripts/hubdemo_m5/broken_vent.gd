## Autoload this script as BrokenVent in the project settings.

extends Node3D

@export var vent_position: Vector3 = Vector3.ZERO
@export var smoke_color: Color = Color(0.5, 0.5, 0.5)

@onready var smoke_particles: GPUParticles3D = $SmokeParticles

func _ready() -> void:
	if not InputMap.has_action("move_forward"):
		InputMap.add_action("move_forward")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_W
		InputMap.action_add_event("move_forward", ev)

	if not InputMap.has_action("jump"):
		InputMap.add_action("jump")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_SPACE
		InputMap.action_add_event("jump", ev)

	if not InputMap.has_action("fire"):
		InputMap.add_action("fire")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("fire", ev)

	if not InputMap.has_action("aim"):
		InputMap.add_action("aim")
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("aim", ev)

	position = vent_position

	if smoke_particles:
		smoke_particles.color_ramp.colors[0] = smoke_color
		smoke_particles.color_ramp.colors[1] = smoke_color * 0.5
