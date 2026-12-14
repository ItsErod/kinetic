extends RefCounted
## Pure data: ARGUS lore lines. No scene access. All static.

const _LINES: Array = [
	{"id": "sp01", "category": "spawn", "text": "You are here.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "sp02", "category": "spawn", "text": "The floor remembers your weight.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "sp03", "category": "spawn", "text": "Another body for the count.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "ms01", "category": "match_start", "text": "Match start. The grid is live.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "ms02", "category": "match_start", "text": "Red and blue. Pick a side.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "ms03", "category": "match_start", "text": "The arena breathes in.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "me01", "category": "match_end", "text": "Match end. The grid goes quiet.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "me02", "category": "match_end", "text": "The score is written in the dark.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "me03", "category": "match_end", "text": "Until the next round.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "sc01", "category": "score", "text": "The number climbs.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "sc02", "category": "score", "text": "A point, a scar.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "sc03", "category": "score", "text": "The tally does not forgive.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "kd01", "category": "kill_death", "text": "You fell. The floor took you.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "kd02", "category": "kill_death", "text": "A body joins the count.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "kd03", "category": "kill_death", "text": "The grid drinks the light.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "mv01", "category": "movement", "text": "Move. The grid is watching.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "mv02", "category": "movement", "text": "Your shadow lags behind.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "mv03", "category": "movement", "text": "The floor hums under your feet.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "tu01", "category": "tutorial", "text": "W A S D to move. Space to jump.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "tu02", "category": "tutorial", "text": "Left click to fire. Right click to aim.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "tu03", "category": "tutorial", "text": "R to reload. Tab for the tablet.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "tu04", "category": "tutorial", "text": "Ctrl or C to crouch. Alt to walk.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "hp01", "category": "hub_pa", "text": "The hub hums. The grid waits.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "hp02", "category": "hub_pa", "text": "A pause between the rounds.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "hp03", "category": "hub_pa", "text": "The dark is patient here.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "gl01", "category": "glitch", "text": "The grid stutters.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "gl02", "category": "glitch", "text": "Something is wrong with the count.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "gl03", "category": "glitch", "text": "The floor flickers. Do not look.", "min_gap_s": 0.0, "trigger": ""},
	{"id": "fi01", "category": "season_finale", "text": "The season ends. The grid remembers everything.", "min_gap_s": 0.0, "trigger": ""},
]


static func all_lines() -> Array:
	var out: Array = []
	for entry in _LINES:
		if entry["category"] == "season_finale":
			continue
		out.append(entry.duplicate())
	return out


static func by_category(cat: String) -> Array:
	var out: Array = []
	for entry in _LINES:
		if entry["category"] == "season_finale":
			continue
		if entry["category"] == cat:
			out.append(entry.duplicate())
	return out


static func get_line(id: String) -> Dictionary:
	for entry in _LINES:
		if entry["id"] == id:
			return entry.duplicate()
	return {}


static func finale_line() -> Dictionary:
	for entry in _LINES:
		if entry["id"] == "fi01":
			return entry.duplicate()
	return {}
