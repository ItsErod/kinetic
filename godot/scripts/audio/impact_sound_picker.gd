extends RefCounted

## Impact sound picker logic.

static func pick(surface: String, last: int) -> int:
	var surfaces := ["concrete", "metal", "glass", "wood"]
	var index = -1
	
	# Iterates through predefined surface types to find a match.
	for i in range(surfaces.size()):
		if surfaces[i] == surface:
			index = i
			break
	
	# Checks if no matching surface was found in the list.
	if index == -1:
		return 0
	
	# Creates a list to store potential sound options.
	var options = []
	for i in range(4):
		# Skips adding the last played sound index to the options.
		if i != last:
			options.append(i)
	
	# Randomly selects one of the available sound options.
	return options[randi() % options.size()]

static func volume_db(speed: float) -> float:
	const MIN_SPEED = 0.0
	const MAX_SPEED = 20.0
	const MIN_DB = -24.0
	const MAX_DB = -6.0
	
	# Clamps the speed value below a minimum threshold.
	if speed < MIN_SPEED:
		return MIN_DB
	elif speed > MAX_SPEED:
		return MAX_DB
	else:
		# Linearly interpolates between min and max dB values based on speed.
		return lerp(MIN_DB, MAX_DB, (speed - MIN_SPEED) / (MAX_SPEED - MIN_SPEED))

## Returns an array of all defined surface types.
static func surfaces() -> Array[String]:
	return ["concrete", "metal", "glass", "wood"]
