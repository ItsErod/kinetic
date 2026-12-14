## Child of a world node; follows the player in group "player".
class_name RainSplashFx
extends Node3D

@export var radius: float = 14.0
@export var emission_amount: int = 120

var _particles: CPUParticles3D
var _mat: StandardMaterial3D
var _player: CharacterBody3D
var _ambience: Node
var _enabled: bool = true
var _intensity: float = 1.0
var _paused: bool = false
var _tick: float = 0.0

func _ready() -> void:
	_build_particles()
	_find_nodes()
	_apply_state()

func _build_particles() -> void:
	_particles = CPUParticles3D.new()
	_particles.amount = emission_amount
	_particles.lifetime = 0.25
	_particles.emitting = false
	_particles.one_shot = false
	_particles.preprocess = 0.0
	_particles.visibility_range = 0.0
	_particles.fixed_fps = 60
	_particles.drawing_order = 0
	_particles.local_coords = false
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particles.emission_box_extents = Vector3(radius, 0.1, radius)
	_particles.direction = Vector3(0, 1, 0)
	_particles.spread = 0.0
	_particles.initial_velocity_min = 0.4
	_particles.initial_velocity_max = 1.2
	_particles.gravity = Vector3(0, -3.0, 0)
	_particles.scale_amount_min = 0.05
	_particles.scale_amount_max = 0.12
	_particles.flatness = 1.0
	_particles.damping_min = 0.0
	_particles.damping_max = 0.0
	_particles.turbulence = 0.0
	_particles.color_initial = Color(0.75, 0.85, 1.0, 0.9)
	_particles.color_ramp = null
	_particles.texture = null
	_particles.material = _make_material()
	add_child(_particles)

func _make_material() -> StandardMaterial3D:
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(0.75, 0.85, 1.0, 0.9)
	_mat.vertex_color_use_as_albedo = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	return _mat

func _find_nodes() -> void:
	_player = get_tree().get_first_node_in_group("player")
	if _player is CharacterBody3D:
		pass
	else:
		_player = null
	_ambience = get_tree().get_first_node_in_group("ambience")

func _apply_state() -> void:
	if _particles == null:
		return
	if not _enabled:
		_particles.emitting = false
		return
	if _paused:
		_particles.emitting = false
		return
	_particles.emitting = true
	_particles.amount = int(emission_amount * _intensity)
	if _particles.amount < 1:
		_particles.amount = 1

func set_intensity(v: float) -> void:
	_intensity = clampf(v, 0.0, 1.0)
	_apply_state()

func set_enabled(v: bool) -> void:
	_enabled = v
	_apply_state()

func _process(delta: float) -> void:
	if _player != null and is_instance_valid(_player):
		position = _player.global_position
		position.y = _player.global_position.y - 0.1
	else:
		_player = get_tree().get_first_node_in_group("player")
		if _player is CharacterBody3D:
			position = _player.global_position
			position.y = _player.global_position.y - 0.1

	if _ambience != null and is_instance_valid(_ambience):
		if "rain_intensity" in _ambience:
			var ri: float = float(_ambience.get("rain_intensity"))
			if ri < 0.05:
				if not _paused:
					_paused = true
					_apply_state()
			else:
				if _paused:
					_paused = false
					_apply_state()
	else:
		_ambience = get_tree().get_first_node_in_group("ambience")
