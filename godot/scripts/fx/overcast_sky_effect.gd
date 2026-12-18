extends Node3D
## Full sky for the open yard. Keep the lighting pass's fog and exposure.

const ZENITH := Color(0.32, 0.36, 0.41)
const HORIZON := Color(0.58, 0.60, 0.62)
const GROUND := Color(0.24, 0.25, 0.26)
const SKY_CURVE := 0.35
const SUN_ANGLE := 0.0
const CLOUD_WIDTH := 1024
const CLOUD_HEIGHT := 512
const CLOUD_FREQUENCY := 0.009
const CLOUD_SHADOW := Color(0.24, 0.27, 0.31, 0.45)
const CLOUD_LIGHT := Color(0.72, 0.74, 0.76, 0.35)


func _ready() -> void:
	add_to_group("overcast_sky_effect")
	if DisplayServer.get_name() != "headless":
		# Let the yard finish installing its environment first.
		_apply_sky.call_deferred()


func _apply_sky() -> void:
	if not is_inside_tree():
		return
	var world := get_world_3d()
	if world == null or world.environment == null:
		return

	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = ZENITH
	material.sky_horizon_color = HORIZON
	material.ground_horizon_color = HORIZON
	material.ground_bottom_color = GROUND
	material.sky_curve = SKY_CURVE
	material.sun_angle_max = SUN_ANGLE
	material.sky_cover = _cloud_cover()

	var sky := Sky.new()
	sky.sky_material = material
	world.environment.sky = sky
	world.environment.background_mode = Environment.BG_SKY


func _cloud_cover() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.frequency = CLOUD_FREQUENCY
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([CLOUD_SHADOW, CLOUD_LIGHT])
	var cover := NoiseTexture2D.new()
	cover.width = CLOUD_WIDTH
	cover.height = CLOUD_HEIGHT
	cover.seamless = true
	cover.color_ramp = ramp
	cover.noise = noise
	return cover
