## Team side light math. Pure static math, no scene nodes required.
## Wire: include as a static utility, e.g. TeamSideGradient.color_at(x).

class_name TeamSideGradient
extends RefCounted

const RED := Color(0.89, 0.15, 0.18)
const BLUE := Color(0.18, 0.49, 1.0)
const NEUTRAL := Color(0.35, 0.35, 0.38)


static func team_weight(x: float, half_width: float = 80.0, neutral_band: float = 25.0) -> Vector2:
	var red_w := 0.0
	var blue_w := 0.0
	var abs_x := absf(x)
	if abs_x < neutral_band:
		red_w = 0.0
		blue_w = 0.0
	elif x < 0.0:
		red_w = _ramp(abs_x, neutral_band, half_width)
		blue_w = 0.0
	else:
		red_w = 0.0
		blue_w = _ramp(abs_x, neutral_band, half_width)
	return Vector2(red_w, blue_w)


static func color_at(x: float) -> Color:
	var w := team_weight(x)
	var total := w.x + w.y
	if total <= 0.0:
		return NEUTRAL
	var red_part := RED * (w.x / total)
	var blue_part := BLUE * (w.y / total)
	var neutral_part := NEUTRAL * (1.0 - total)
	return red_part + blue_part + neutral_part


static func _ramp(abs_x: float, neutral_band: float, half_width: float) -> float:
	if half_width <= neutral_band:
		return 1.0
	var span := half_width - neutral_band
	var t := (abs_x - neutral_band) / span
	t = clampf(t, 0.0, 1.0)
	return t
