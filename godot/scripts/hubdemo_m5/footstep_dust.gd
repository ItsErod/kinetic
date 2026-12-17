## Autoload this script as "footstep_dust" in the project settings.

extends Node3D

@export var dust_color: Color = Color(0.5, 0.5, 0.5)
@export var spread: float = 1.0

@onready var particles: CPUParticles3D = $Particles

func _ready() -> void:
	if not InputMap.has_action("move_forward"):
		InputMap.add_action("move_forward")
	
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	if not InputMap.action_has_event("move_forward", ev):
		InputMap.action_add_event("move_forward", ev)
	
	if not particles:
		particles = CPUParticles3D.new()
		add_child(particles)
	
	particles.color_ramp.interpolate = true
	particles.color_ramp.colors = [Color(1, 1, 1), dust_color]
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = spread
	particles.lifetime_randomness = 0.5
	particles.speed_scale = 1.0
	particles.gravity = Vector3.DOWN * 5.0

func _process(delta: float) -> void:
	if Input.is_action_pressed("move_forward"):
		emit_footstep_dust()
	
func emit_footstep_dust() -> void:
	particles.transform.origin = get_global_transform().origin
	particles.one_shot = true
	particles.emit()
