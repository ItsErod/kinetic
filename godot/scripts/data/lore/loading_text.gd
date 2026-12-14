## Autoload or static data: loading screen text for KINETIC.
extends RefCounted


static func title_line() -> String:
	return "KINETIC"


static func subtitle() -> String:
	return "Blackwater Ridge. Season 0: Breach."


static func lore_lines() -> Array:
	return [
		{"id": "lore_01", "text": "The ridge was quiet before the breach. Now the wind carries static."},
		{"id": "lore_02", "text": "Blackwater Ridge was a listening post. It heard things that should not have been heard."},
		{"id": "lore_03", "text": "Season 0 ended with a door that was never built. Season 1 begins with the door open."},
		{"id": "lore_04", "text": "The breach did not come from outside. It came from the signal."},
		{"id": "lore_05", "text": "Every antenna on the ridge still points at the same empty sky."},
		{"id": "lore_06", "text": "The static has a rhythm. The rhythm has a name. The name is not ours."},
		{"id": "lore_07", "text": "We built the ridge to listen. We did not build it to answer."},
		{"id": "lore_08", "text": "The last transmission was a single tone. It is still playing."},
	]


static func tip_lines() -> Array:
	return [
		{"id": "tip_01", "text": "Hold aim to track targets. Release to recover faster."},
		{"id": "tip_02", "text": "Crouch to reduce your profile. Walk to move quietly."},
		{"id": "tip_03", "text": "Reload early. A dry magazine is a dead one."},
		{"id": "tip_04", "text": "Use the tablet to check your loadout between rounds."},
		{"id": "tip_05", "text": "The ridge is small. Know your angles before the fight starts."},
		{"id": "tip_06", "text": "Static on the comms means a breach is near. Move."},
		{"id": "tip_07", "text": "Do not trust the quiet. The quiet is the warning."},
		{"id": "tip_08", "text": "Season 0: Breach. Learn the map. Survive the signal."},
	]


static func pick(rng_seed: int, count: int) -> Array:
	var lore := lore_lines()
	var tips := tip_lines()
	if lore.is_empty() and tips.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var result: Array = []
	var li := 0
	var ti := 0
	for i in count:
		var use_lore: bool = (i % 2 == 0)
		if use_lore:
			if lore.is_empty():
				use_lore = false
			else:
				var idx := li % lore.size()
				result.append(lore[idx])
				li += 1
		if not use_lore:
			if tips.is_empty():
				if lore.is_empty():
					break
				var idx2 := li % lore.size()
				result.append(lore[idx2])
				li += 1
			else:
				var idx3 := ti % tips.size()
				result.append(tips[idx3])
				ti += 1
	return result
