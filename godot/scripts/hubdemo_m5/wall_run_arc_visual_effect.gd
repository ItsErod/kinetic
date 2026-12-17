## Autoload this script in the project settings under "hubdemo_m5/WallRunArcVisualEffect".

extends Node3D

@export var emission_rate: int = 10
@export var lifetime: float = 2.0

@onready var particles: CPUParticles3D = $Particles

func _ready() -> void:
	if not InputMap.has_action("wall_run"):
		InputMap.add_action("wall_run")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.action_has_event("wall_run", ev):
		InputMap.action_add_event("wall_run", ev)

	particles.emission_rate = emission_rate
	particles.lifetime = lifetime

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("wall_run"):
		particles.one_shot = true
		particles.emit()
