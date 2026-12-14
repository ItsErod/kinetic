extends Node

const SDFGI_CASCADES := 4
const SDFGI_MIN_CELL_SIZE := 0.25
const SDFGI_BOUNCE_FEEDBACK := 0.55
const SDFGI_ENERGY := 1.0
const SDFGI_NORMAL_BIAS := 1.1
const SDFGI_PROBE_BIAS := 1.1
const PROBE_RAY_COUNT := 3
const FRAMES_TO_CONVERGE := 30

const SSIL_RADIUS := 5.0
const SSIL_INTENSITY := 1.0
const SSIL_SHARPNESS := 0.98
const SSIL_NORMAL_REJECTION := 1.0

const SSAO_RADIUS := 1.5
const SSAO_INTENSITY := 2.0
const SSAO_POWER := 1.6
const SSAO_DETAIL := 0.5
const SSAO_HORIZON := 0.06
const SSAO_SHARPNESS := 0.9
const SSAO_LIGHT_AFFECT := 0.25
const SSAO_AO_CHANNEL_AFFECT := 0.5

const SSR_MAX_STEPS := 128
const SSR_FADE_IN := 0.15
const SSR_FADE_OUT := 2.0
const SSR_DEPTH_TOLERANCE := 0.2

const SKY_CONTRIBUTION := 0.6
const AMBIENT_COLOR := Color(0.45, 0.44, 0.42)
const AMBIENT_ENERGY := 0.25


func _ready() -> void:
	add_to_group("gi_rig")
	if DisplayServer.get_name() == "headless":
		print("GI_RIG skipped: headless")
		return

	# Let the lighting pass finish setting up the world first.
	await get_tree().process_frame
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return

	var worlds := get_tree().root.find_children("*", "WorldEnvironment", true, false)
	if worlds.is_empty():
		push_warning("GI_RIG missing WorldEnvironment")
		return
	var world := worlds[0] as WorldEnvironment
	if world == null or world.environment == null:
		push_warning("GI_RIG missing Environment resource")
		return

	# Keep other worlds using the original resource unchanged.
	var env := world.environment.duplicate() as Environment
	if env == null:
		push_warning("GI_RIG could not duplicate Environment")
		return
	apply_to(env)
	world.environment = env
	_check_setting("probe_ray_count", PROBE_RAY_COUNT)
	_check_setting("frames_to_converge", FRAMES_TO_CONVERGE)
	print("GI_RIG sdfgi=on cascades=4 ssil=on ssao=on ssr=on")


static func _check_setting(key: String, expected: int) -> void:
	var value = ProjectSettings.get_setting("rendering/global_illumination/sdfgi/" + key)
	if value != expected:
		push_warning("GI_RIG SDFGI %s is %s, expected %d" % [key, value, expected])


static func apply_to(env: Environment) -> void:
	if env == null:
		return
	env.sdfgi_enabled = true
	env.sdfgi_cascades = SDFGI_CASCADES
	env.sdfgi_min_cell_size = SDFGI_MIN_CELL_SIZE
	env.sdfgi_y_scale = Environment.SDFGI_Y_SCALE_75_PERCENT
	env.sdfgi_use_occlusion = true
	env.sdfgi_read_sky_light = true
	env.sdfgi_bounce_feedback = SDFGI_BOUNCE_FEEDBACK
	env.sdfgi_energy = SDFGI_ENERGY
	env.sdfgi_normal_bias = SDFGI_NORMAL_BIAS
	env.sdfgi_probe_bias = SDFGI_PROBE_BIAS

	env.ssil_enabled = true
	env.ssil_radius = SSIL_RADIUS
	env.ssil_intensity = SSIL_INTENSITY
	env.ssil_sharpness = SSIL_SHARPNESS
	env.ssil_normal_rejection = SSIL_NORMAL_REJECTION

	env.ssao_enabled = true
	env.ssao_radius = SSAO_RADIUS
	env.ssao_intensity = SSAO_INTENSITY
	env.ssao_power = SSAO_POWER
	env.ssao_detail = SSAO_DETAIL
	env.ssao_horizon = SSAO_HORIZON
	env.ssao_sharpness = SSAO_SHARPNESS
	env.ssao_light_affect = SSAO_LIGHT_AFFECT
	env.ssao_ao_channel_affect = SSAO_AO_CHANNEL_AFFECT

	env.ssr_enabled = true
	env.ssr_max_steps = SSR_MAX_STEPS
	env.ssr_fade_in = SSR_FADE_IN
	env.ssr_fade_out = SSR_FADE_OUT
	env.ssr_depth_tolerance = SSR_DEPTH_TOLERANCE

	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = SKY_CONTRIBUTION
	env.ambient_light_color = AMBIENT_COLOR
	env.ambient_light_energy = AMBIENT_ENERGY


static func self_test() -> bool:
	var env := Environment.new()
	apply_to(env)
	return env.sdfgi_enabled and env.ssil_enabled and env.ssao_enabled and env.ssr_enabled
