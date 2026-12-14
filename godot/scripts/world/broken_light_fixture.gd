class_name BrokenLightFixture
extends Node3D
## A seeded faulty lamp. Connect sparked to an optional spark effect.

signal sparked

@export var seed_value: int = 522
@export var max_energy: float = 2.0
@export var broken: bool = true

var _rng := RandomNumberGenerator.new()
var _light: OmniLight3D
var _material: StandardMaterial3D
var _lit: bool = false
var _was_broken: bool = true
var _remaining: float = 0.0
var _flashes_left: int = 0


func _ready() -> void:
	_rng.seed = seed_value
	_light = OmniLight3D.new()
	_light.name = "FixtureLight"
	_light.light_color = Color(1.0, 0.84, 0.58)
	_light.omni_range = 5.0
	_light.shadow_enabled = false
	add_child(_light)

	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(0.18, 0.16, 0.12)
	_material.emission = _light.light_color
	_material.emission_enabled = true
	var box := BoxMesh.new()
	box.size = Vector3(0.28, 0.08, 0.12)
	var bulb := MeshInstance3D.new()
	bulb.name = "FixtureBulb"
	bulb.mesh = box
	bulb.material_override = _material
	add_child(bulb)

	_was_broken = broken
	_remaining = _rng.randf_range(0.8, 3.5)
	_set_lit(not broken)


func _process(delta: float) -> void:
	if not broken:
		_was_broken = false
		_set_lit(true)
		return
	if not _was_broken:
		_was_broken = true
		_flashes_left = 0
		_remaining = _rng.randf_range(0.8, 3.5)
		_set_lit(false)
		return

	_remaining -= delta
	if _remaining > 0.0:
		return
	if _lit:
		_set_lit(false)
		if _flashes_left > 0:
			_remaining = _rng.randf_range(0.07, 0.25)
		else:
			_remaining = _rng.randf_range(0.8, 3.5)
		return

	if _flashes_left == 0:
		_flashes_left = _rng.randi_range(1, 3)
	_flashes_left -= 1
	_remaining = _rng.randf_range(0.05, 0.2)
	_set_lit(true)
	if _rng.randf() < 0.2:
		sparked.emit()


func _set_lit(value: bool) -> void:
	_lit = value
	var energy := maxf(max_energy, 0.0) if value else 0.0
	if is_instance_valid(_light):
		_light.light_energy = energy
		_light.visible = value
	if _material != null:
		_material.emission_energy_multiplier = energy
