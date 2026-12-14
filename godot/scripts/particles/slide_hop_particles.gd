extends Node3D
## SlideHopParticles emits a fading burst at the runner's feet on slide takeoff.

const DEFAULT_COLOR := Color(0.55, 0.88, 1.0, 0.85)
const DEFAULT_COUNT := 18
const DEFAULT_LIFETIME := 0.32
const MIN_COUNT := 1
const MIN_LIFETIME := 0.01
const FLOOR_OFFSET := 0.04
const CHIP_SIZE := Vector3(0.035, 0.035, 0.085)
const SPREAD_DEGREES := 48.0
const MIN_SPEED := 1.2
const MAX_SPEED := 3.6
const LIFT := 0.65
const GRAVITY := Vector3(0.0, -7.0, 0.0)
const MIN_SCALE := 0.4
const MAX_SCALE := 1.0
const BURST_EXPLOSIVENESS := 1.0

@export var particle_color: Color = DEFAULT_COLOR
@export var particle_count: int = DEFAULT_COUNT
@export var particle_lifetime: float = DEFAULT_LIFETIME

var _burst: CPUParticles3D
var _sliding := false


func _ready() -> void:
	add_to_group("particles")
	if DisplayServer.get_name() == "headless":
		set_physics_process(false)
		return

	_burst = CPUParticles3D.new()
	_burst.emitting = false
	_burst.one_shot = true
	_burst.explosiveness = BURST_EXPLOSIVENESS
	_burst.local_coords = false
	_burst.top_level = true
	_burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_burst.spread = SPREAD_DEGREES
	_burst.initial_velocity_min = MIN_SPEED
	_burst.initial_velocity_max = MAX_SPEED
	_burst.gravity = GRAVITY
	_burst.scale_amount_min = MIN_SCALE
	_burst.scale_amount_max = MAX_SCALE
	_burst.mesh = _make_chip()

	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color(Color.WHITE, 0.0)])
	_burst.color_ramp = fade
	add_child(_burst)


func _make_chip() -> BoxMesh:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true

	var chip := BoxMesh.new()
	chip.size = CHIP_SIZE
	chip.material = material
	return chip


# Only poll while waiting for the player to enter the tree.
func _physics_process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not player.has_signal("jumped"):
		return
	if not player.has_signal("slide_started") or not player.has_signal("slide_ended"):
		return

	player.connect("slide_started", _on_slide_started)
	player.connect("slide_ended", _on_slide_ended)
	player.connect("jumped", _on_jumped)
	player.tree_exiting.connect(_on_player_exiting.bind(player), CONNECT_ONE_SHOT)
	set_physics_process(false)


func _on_player_exiting(player: Node) -> void:
	player.disconnect("slide_started", _on_slide_started)
	player.disconnect("slide_ended", _on_slide_ended)
	player.disconnect("jumped", _on_jumped)
	_sliding = false
	set_physics_process(true)


func _on_slide_started(_runner: Node) -> void:
	_sliding = true


func _on_slide_ended(_runner: Node) -> void:
	_sliding = false


# The slide ability consumes the jump before it emits slide_ended.
func _on_jumped(runner: Node) -> void:
	if not _sliding or not runner is CharacterBody3D:
		return
	_sliding = false
	var horizontal: Vector3 = runner.velocity.slide(Vector3.UP)
	emit_slide_hop(runner.global_position, horizontal)


## Start a world-space burst at ground level, trailing the direction of travel.
func emit_slide_hop(origin: Vector3, horizontal_velocity: Vector3) -> void:
	if not is_instance_valid(_burst) or not _burst.is_inside_tree():
		return

	_burst.global_position = origin + Vector3.UP * FLOOR_OFFSET
	_burst.direction = (Vector3.UP * LIFT - horizontal_velocity.normalized()).normalized()
	_burst.color = particle_color
	# Changing the amount reallocates the particle buffer.
	var count := maxi(MIN_COUNT, particle_count)
	if _burst.amount != count:
		_burst.amount = count
	_burst.lifetime = maxf(MIN_LIFETIME, particle_lifetime)
	_burst.restart()
