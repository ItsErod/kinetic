extends Node3D
## Steam drifts inward from three north wall vents in hub_pipes_trays.gd.

const VENT_POSITIONS := [
	Vector3(-24.0, 3.0, -59.8),
	Vector3(0.0, 3.0, -59.8),
	Vector3(24.0, 3.0, -59.8),
]
const DEFAULT_DURATION := 2.8
const MIN_DURATION := 0.1
const PUFF_COUNT := 24
const PUFF_SIZE := Vector2(1.4, 1.4)
const SPREAD_DEGREES := 22.0
const SPEED_MIN := 0.45
const SPEED_MAX := 0.85
const LIFT := Vector3(0.0, 0.38, 0.0)
const START_SCALE := 0.28
const PEAK_AGE := 0.18
const STEAM_COLOR := Color(0.85, 0.92, 1.0, 0.16)
const CLEAR := Color(1.0, 1.0, 1.0, 0.0)

@export var steam_texture: Texture2D
## Lifetime in seconds of each puff in the continuous plume.
@export var steam_duration: float = DEFAULT_DURATION


func _ready() -> void:
	add_to_group(&"hub_fx")
	if DisplayServer.get_name() == "headless":
		return

	var quad := _make_quad()
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, PEAK_AGE, 1.0])
	fade.colors = PackedColorArray([CLEAR, STEAM_COLOR, CLEAR])
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, START_SCALE))
	growth.add_point(Vector2.ONE)

	for vent in VENT_POSITIONS:
		var steam := CPUParticles3D.new()
		steam.position = vent
		steam.mesh = quad
		steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		steam.amount = PUFF_COUNT
		steam.lifetime = maxf(MIN_DURATION, steam_duration)
		steam.direction = Vector3.BACK
		steam.spread = SPREAD_DEGREES
		steam.initial_velocity_min = SPEED_MIN
		steam.initial_velocity_max = SPEED_MAX
		steam.gravity = LIFT
		steam.color_ramp = fade
		steam.scale_amount_curve = growth
		steam.emitting = true
		add_child(steam)


func _make_quad() -> QuadMesh:
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	if steam_texture != null:
		material.albedo_texture = steam_texture
	else:
		var soft_edge := GradientTexture2D.new()
		soft_edge.fill = GradientTexture2D.FILL_RADIAL
		soft_edge.fill_from = Vector2(0.5, 0.5)
		soft_edge.fill_to = Vector2(1.0, 0.5)
		soft_edge.gradient = Gradient.new()
		soft_edge.gradient.colors = PackedColorArray([Color.WHITE, CLEAR])
		material.albedo_texture = soft_edge

	var quad := QuadMesh.new()
	quad.size = PUFF_SIZE
	quad.material = material
	return quad
