extends RefCounted

## Static class for formatting kill feed messages and providing team colors.

static func format(killer: String, victim: String, weapon: String, headshot: bool, killer_team: String) -> String:
	var formatted_killer := trim_name(killer)
	var formatted_victim := trim_name(victim)
	var formatted_weapon := trim_name(weapon)
	
	var hs_suffix := ""
	if headshot:
		hs_suffix = " (HS)"
	
	return "[" + killer_team + "] " + formatted_killer + " > " + formatted_victim + " (" + formatted_weapon + hs_suffix + ")"

## Returns the color associated with a given team identifier.
static func color_for(team: String) -> Color:
	match team.to_upper():
		"R":
			return Color(1.0, 0.25, 0.2)
		"B":
			return Color(0.25, 0.55, 1.0)
		_:
			return Color(1.0, 1.0, 1.0)

## Trims a player's name to a specified maximum length, appending a tilde if truncated.
static func trim_name(name: String, max_len: int = 14) -> String:
	if name.length() <= max_len:
		return name
	else:
		return name.left(max_len - 1) + "~"
