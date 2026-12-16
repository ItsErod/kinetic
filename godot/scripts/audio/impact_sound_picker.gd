extends RefCounted

## Impact sound picker logic.

static func pick(surface: String, last: int) -> int:
	var surfaces := ["concrete", "metal", "glass", "wood"]
	var index = -1
	
	for i in range(surfaces.size()):
		if surfaces[i] == surface:
			index = i
			break
	
	if index == -1:
		return 0
	
	var options = []
	for i in range(4):
		if i != last:
			options.append(i)
	
	return options[randi() % options.size()]

static func volume_db(speed: float) -> float:
	const MIN_SPEED = 0.0
	const MAX_SPEED = 20.0
	const MIN_DB = -24.0
	const MAX_DB = -6.0
	
	if speed < MIN_SPEED:
		return MIN_DB
	elif speed > MAX_SPEED:
		return MAX_DB
	else:
		return lerp(MIN_DB, MAX_DB, (speed - MIN_SPEED) / (MAX_SPEED - MIN_SPEED))

## Returns an array of all defined surface types.
static func surfaces() -> Array[String]:
	return ["concrete", "metal", "glass", "wood"]
