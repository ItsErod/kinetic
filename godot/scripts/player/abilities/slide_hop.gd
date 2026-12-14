extends Node3D

@export var slide_hop_cooldown: float = 1.5
@export var slide_hop_speed_multiplier: float = 1.5
@export var slide_hop_duration: float = 0.2
@export var slide_hop_visual_effect: String = "res://assets/particles/slide_hop_effect.tres"

var last_slide_hop_time: float = 0.0
var is_sliding: bool = false
var is_hopping: bool = false
var slide_hop_effect: GPUParticles3D

signal slide_hop_performed

func _ready() -> void:
	if ResourceLoader.exists(slide_hop_visual_effect):
		slide_hop_effect = load(slide_hop_visual_effect).instantiate()
		slide_hop_effect.visible = false
		add_child(slide_hop_effect)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("crouch") and not is_hopping and Time.get_ticks_msec() / 1000.0 - last_slide_hop_time > slide_hop_cooldown:
		is_sliding = true
		last_slide_hop_time = Time.get_ticks_msec() / 1000.0

	if is_sliding and Input.is_action_just_released("crouch"):
		is_sliding = false
		start_slide_hop()

func start_slide_hop() -> void:
	if not is_sliding or is_hopping:
		return

	is_hopping = true
	var velocity = get_parent().velocity
	velocity.y += slide_hop_speed_multiplier * float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8))
	get_parent().velocity = velocity

	if slide_hop_effect:
		slide_hop_effect.position = global_transform.origin
		slide_hop_effect.visible = true
		slide_hop_effect.one_shot = true
		slide_hop_effect.emitting = true

	call_deferred("_end_slide_hop")

	emit_signal("slide_hop_performed")

func _end_slide_hop() -> void:
	is_hopping = false
	if slide_hop_effect:
		slide_hop_effect.visible = false
