extends Node3D

const POOL_SIZE := 8
const PARTICLES_PER_STEP := 12
const LIFETIME := 0.48
const FOOT_OFFSET := 0.13
const FLOOR_CLEARANCE := 0.035
const SPREAD_DEGREES := 65.0
const SPEED_MIN := 0.32
const SPEED_MAX := 0.85
const GRAVITY := Vector3(0.0, -0.45, 0.0)
const SIZE_MIN := 0.06
const SIZE_MAX := 0.18
const DUST := Color(0.81, 0.72, 0.58, 0.35)
const CLEAR := Color(0.81, 0.72, 0.58, 0.0)

var _puffs: Array[CPUParticles3D] = []
var _next := 0


func _ready() -> void:
	add_to_group("hub_dust")
	if DisplayServer.get_name() == "headless":
		return

	var falloff := Gradient.new()
	falloff.colors = PackedColorArray([Color.WHITE, Color.TRANSPARENT])
	var texture := GradientTexture2D.new()
	texture.gradient = falloff
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2.ONE * 0.5
	texture.fill_to = Vector2(1.0, 0.5)

	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	var quad := QuadMesh.new()
	quad.material = material
	var fade := Gradient.new()
	fade.colors = PackedColorArray([DUST, CLEAR])

	# Overlapping steps leave independent clouds at their contact points.
	for i in POOL_SIZE:
		var puff := CPUParticles3D.new()
		puff.emitting = false
		puff.one_shot = true
		puff.explosiveness = 1.0
		puff.amount = PARTICLES_PER_STEP
		puff.lifetime = LIFETIME
		puff.direction = Vector3.UP
		puff.spread = SPREAD_DEGREES
		puff.gravity = GRAVITY
		puff.initial_velocity_min = SPEED_MIN
		puff.initial_velocity_max = SPEED_MAX
		puff.scale_amount_min = SIZE_MIN
		puff.scale_amount_max = SIZE_MAX
		puff.color_ramp = fade
		puff.mesh = quad
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		_puffs.append(puff)
	_connect_events.call_deferred()


func _connect_events() -> void:
	if not is_inside_tree():
		return
	var events := get_tree().get_first_node_in_group("anim_events")
	if events != null and events.has_signal("footstep"):
		events.connect("footstep", _on_footstep)


func _on_footstep(runner: Node, foot: String, _surface: String, strength: float) -> void:
	if not is_instance_valid(runner) or not runner is Node3D or not runner.is_inside_tree():
		return
	if _puffs.is_empty() or strength <= 0.0:
		return
	var body := runner as Node3D
	var side := -FOOT_OFFSET if foot == "left" else FOOT_OFFSET
	var puff := _puffs[_next]
	_next = (_next + 1) % _puffs.size()
	puff.global_position = body.global_position + body.global_basis.x.normalized() * side + Vector3.UP * FLOOR_CLEARANCE
	puff.restart()
	puff.emitting = true
