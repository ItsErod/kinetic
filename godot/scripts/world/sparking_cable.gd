class_name SparkingCable
extends Node3D
## Add an optional AudioStreamPlayer3D child named SparkSound with a stream.

@export var min_interval: float = 2.0
@export var max_interval: float = 6.0
## Zero randomizes the timing; other values produce repeatable intervals.
@export var seed_value: int = 0

const FLASH_ENERGY: float = 2.0
const FLASH_DURATION: float = 0.12

var _rng := RandomNumberGenerator.new()
var _remaining: float = 0.0
var _sparks: GPUParticles3D
var _flash: OmniLight3D


func _ready() -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value
	_build_sparks()
	_flash = OmniLight3D.new()
	_flash.name = "SparkFlash"
	_flash.light_color = Color(1.0, 0.65, 0.2)
	_flash.light_energy = 0.0
	_flash.omni_range = 3.0
	_flash.shadow_enabled = false
	add_child(_flash)
	_remaining = _next_interval()


func _build_sparks() -> void:
	_sparks = GPUParticles3D.new()
	_sparks.name = "Sparks"
	_sparks.emitting = false
	_sparks.amount = 18
	_sparks.lifetime = 0.45
	_sparks.one_shot = true
	_sparks.explosiveness = 1.0
	_sparks.local_coords = false
	_sparks.visibility_aabb = AABB(Vector3(-3.0, -3.0, -3.0), Vector3(6.0, 6.0, 6.0))
	_sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3.DOWN
	motion.spread = 75.0
	motion.initial_velocity_min = 1.5
	motion.initial_velocity_max = 4.0
	motion.gravity = Vector3(0.0, -5.0, 0.0)
	_sparks.process_material = motion
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.8, 0.3)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.5, 0.1)
	material.emission_energy_multiplier = 2.0
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var spark_mesh := QuadMesh.new()
	spark_mesh.size = Vector2(0.025, 0.08)
	spark_mesh.material = material
	_sparks.draw_pass_1 = spark_mesh
	add_child(_sparks)


func _next_interval() -> float:
	var low := min_interval if is_finite(min_interval) else 2.0
	var high := max_interval if is_finite(max_interval) else 6.0
	var minimum := maxf(0.01, minf(low, high))
	var maximum := maxf(minimum, maxf(low, high))
	return _rng.randf_range(minimum, maximum)


func _process(delta: float) -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	if is_instance_valid(_flash):
		_flash.light_energy = move_toward(
			_flash.light_energy, 0.0, delta * FLASH_ENERGY / FLASH_DURATION)
	_remaining -= delta
	if _remaining <= 0.0:
		_remaining = _next_interval()
		_burst()


func _burst() -> void:
	if is_instance_valid(_sparks) and _sparks.has_method("restart"):
		_sparks.restart()
		_sparks.emitting = true
	if is_instance_valid(_flash):
		_flash.light_energy = FLASH_ENERGY
	var sound := get_node_or_null("SparkSound") as AudioStreamPlayer3D
	if is_instance_valid(sound) and not sound.is_queued_for_deletion():
		if sound.stream != null and sound.has_method("play"):
			sound.play()
