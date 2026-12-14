extends Node3D
## Low wisps rise from puddle surfaces and marked steam outlets.

const PUFF_COUNT := 12
const LIFETIME := 2.4
const PUFF_SIZE := Vector2(0.85, 0.85)
const SOURCE_RADIUS := 0.18
const SPREAD_DEGREES := 28.0
const SPEED_MIN := 0.16
const SPEED_MAX := 0.32
const LIFT := Vector3(0.04, 0.12, 0.0)
const START_SCALE := 0.25
const PEAK_AGE := 0.2
const STEAM_COLOR := Color(0.85, 0.92, 1.0, 0.14)
const CLEAR := Color(1.0, 1.0, 1.0, 0.0)


func _ready() -> void:
	add_to_group(&"hub_steam")
	if DisplayServer.get_name() == "headless":
		return
	_build_plumes.call_deferred()


func _build_plumes() -> void:
	if not is_inside_tree():
		return
	var sources: Array[Vector3] = []
	for vent in get_tree().get_nodes_in_group(&"steam_vent"):
		if vent is Marker3D:
			sources.append(vent.global_position)
	for puddles in get_tree().get_nodes_in_group(&"puddles"):
		for puddle in puddles.get_children():
			if puddle is Decal:
				# The bottom of the decal volume sits on the water surface.
				sources.append(puddle.to_global(Vector3.DOWN * puddle.size.y * 0.5))
	if sources.is_empty():
		return

	var quad := _make_quad()
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, PEAK_AGE, 1.0])
	fade.colors = PackedColorArray([CLEAR, STEAM_COLOR, CLEAR])
	var growth := Curve.new()
	growth.add_point(Vector2(0.0, START_SCALE))
	growth.add_point(Vector2.ONE)

	for source in sources:
		var plume := CPUParticles3D.new()
		plume.position = to_local(source)
		plume.mesh = quad
		plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		plume.amount = PUFF_COUNT
		plume.lifetime = LIFETIME
		plume.preprocess = LIFETIME
		plume.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		plume.emission_sphere_radius = SOURCE_RADIUS
		plume.direction = Vector3.UP
		plume.spread = SPREAD_DEGREES
		plume.initial_velocity_min = SPEED_MIN
		plume.initial_velocity_max = SPEED_MAX
		plume.gravity = LIFT
		plume.color_ramp = fade
		plume.scale_amount_curve = growth
		plume.emitting = true
		add_child(plume)


func _make_quad() -> QuadMesh:
	var texture := GradientTexture2D.new()
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.colors = PackedColorArray([Color.WHITE, CLEAR])

	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture

	var quad := QuadMesh.new()
	quad.size = PUFF_SIZE
	quad.material = material
	return quad
