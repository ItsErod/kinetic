## Autoload or plain script: pure data for team side lighting.
## Use: TeamSideLightConfig.side("red") or TeamSideLightConfig.blend_at(x)

class_name TeamSideLightConfig
extends RefCounted


static func side(team: String) -> Dictionary:
	match team:
		"red":
			return {
				"colour": Color("#E3262E"),
				"energy": 1.4,
				"range": 14.0,
				"spacing": 6.0,
				"height": 3.2,
				"x_from": -60.0,
				"x_to": -15.0,
			}
		"blue":
			return {
				"colour": Color("#2E7DFF"),
				"energy": 1.4,
				"range": 14.0,
				"spacing": 6.0,
				"height": 3.2,
				"x_from": 15.0,
				"x_to": 60.0,
			}
		_:
			return {
				"colour": Color(0.5, 0.5, 0.5, 1.0),
				"energy": 0.8,
				"range": 10.0,
				"spacing": 8.0,
				"height": 3.0,
				"x_from": -15.0,
				"x_to": 15.0,
			}


static func blend_at(x: float) -> Dictionary:
	var red := side("red")
	var blue := side("blue")
	var neutral := side("neutral")

	var red_colour: Color = red["colour"]
	var blue_colour: Color = blue["colour"]
	var neutral_colour: Color = neutral["colour"]

	var red_energy: float = red["energy"]
	var blue_energy: float = blue["energy"]
	var neutral_energy: float = neutral["energy"]

	var red_range: float = red["range"]
	var blue_range: float = blue["range"]
	var neutral_range: float = neutral["range"]

	var red_spacing: float = red["spacing"]
	var blue_spacing: float = blue["spacing"]
	var neutral_spacing: float = neutral["spacing"]

	var red_height: float = red["height"]
	var blue_height: float = blue["height"]
	var neutral_height: float = neutral["height"]

	var red_x_from: float = red["x_from"]
	var red_x_to: float = red["x_to"]
	var blue_x_from: float = blue["x_from"]
	var blue_x_to: float = blue["x_to"]
	var neutral_x_from: float = neutral["x_from"]
	var neutral_x_to: float = neutral["x_to"]

	var t: float = 0.0
	var in_red_zone := x <= red_x_to
	var in_blue_zone := x >= blue_x_from
	var in_neutral_zone := x >= neutral_x_from and x <= neutral_x_to

	if in_red_zone:
		t = 1.0
	elif in_blue_zone:
		t = 0.0
	elif in_neutral_zone:
		var span: float = neutral_x_to - neutral_x_from
		if span > 0.0:
			t = (x - neutral_x_from) / span
		else:
			t = 0.5
	else:
		t = 0.5

	var colour := red_colour.lerp(blue_colour, t)
	var energy := lerpf(red_energy, blue_energy, t)
	var range_val := lerpf(red_range, blue_range, t)
	var spacing := lerpf(red_spacing, blue_spacing, t)
	var height := lerpf(red_height, blue_height, t)

	return {
		"colour": colour,
		"energy": energy,
		"range": range_val,
		"spacing": spacing,
		"height": height,
		"x_from": red_x_from,
		"x_to": blue_x_to,
	}
