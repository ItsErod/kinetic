extends RefCounted
## Muted daytime grading with saturation reserved for red and blue team hues.

const SIZE := 32
const SATURATION := 0.78
const CURVE_STRENGTH := 0.12
const BLACK_POINT := 0.025
const SHADOW_TINT := Color(0.97, 1.0, 1.04)
const HIGHLIGHT_TINT := Color(1.04, 1.0, 0.94)
const TINT_STRENGTH := 0.10
const POP_HUES := [0.986, 0.597]
const POP_WIDTH := 0.07
const POP_BOOST := 1.20
const OFFTEAM_SAT_CAP := 0.45


static func grade_color(c: Color) -> Color:
	var luma := c.get_luminance()
	var graded := Color(luma, luma, luma, c.a).lerp(c, SATURATION)
	graded.r = _curve(graded.r)
	graded.g = _curve(graded.g)
	graded.b = _curve(graded.b)
	graded.r = BLACK_POINT + graded.r * (1.0 - BLACK_POINT)
	graded.g = BLACK_POINT + graded.g * (1.0 - BLACK_POINT)
	graded.b = BLACK_POINT + graded.b * (1.0 - BLACK_POINT)

	luma = graded.get_luminance()
	graded *= Color.WHITE.lerp(SHADOW_TINT, TINT_STRENGTH * (1.0 - luma))
	graded *= Color.WHITE.lerp(HIGHLIGHT_TINT, TINT_STRENGTH * luma)

	var hue := graded.h
	var saturation := graded.s
	var team_hue := false
	for pop_hue: float in POP_HUES:
		var distance := absf(hue - pop_hue)
		distance = minf(distance, 1.0 - distance)
		if distance <= POP_WIDTH:
			team_hue = true
			break
	if team_hue:
		saturation = clampf(saturation * POP_BOOST, 0.0, 1.0)
	else:
		saturation = clampf(saturation, 0.0, OFFTEAM_SAT_CAP)
	return Color.from_hsv(hue, saturation, graded.v, c.a)


static func _curve(value: float) -> float:
	return clampf(value + CURVE_STRENGTH * sin((value - 0.5) * TAU) * 0.5, 0.0, 1.0)


static func build_image_array() -> Array[Image]:
	var images: Array[Image] = []
	var denominator := float(SIZE - 1)
	for blue in range(SIZE):
		var image := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)
		if image == null:
			return []
		for green in range(SIZE):
			for red in range(SIZE):
				var sample := Color(red / denominator, green / denominator, blue / denominator)
				image.set_pixel(red, green, grade_color(sample))
		images.append(image)
	return images


static func build_texture() -> ImageTexture3D:
	var images := build_image_array()
	if images.size() != SIZE:
		return null
	var texture := ImageTexture3D.new()
	var error := texture.create(Image.FORMAT_RGB8, SIZE, SIZE, SIZE, false, images)
	if error != OK:
		return null
	return texture


static func apply_to(env: Environment) -> bool:
	if env == null:
		return false
	var texture := build_texture()
	if texture == null:
		return false
	env.adjustment_enabled = true
	env.adjustment_color_correction = texture
	return true


static func self_check() -> bool:
	var black := grade_color(Color(0.0, 0.0, 0.0))
	var white := grade_color(Color(1.0, 1.0, 1.0))
	var red := grade_color(Color(1.0, 0.0, 0.0))
	var grey_green := grade_color(Color(0.4, 0.5, 0.4))
	return (
		black.r >= 0.02
		and white.r < 1.01 and white.g < 1.01 and white.b < 1.01
		and red.s > grey_green.s
	)
