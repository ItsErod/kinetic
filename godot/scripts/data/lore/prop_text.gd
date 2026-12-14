## Autoload or plain script: static lore text for loading and hub props.
extends RefCounted


static func bay_sign() -> String:
	return "DOCK BAY"


static func bay_label(n: int) -> String:
	var i := clampi(n, 1, 12)
	return "BAY %02d" % i


static func name_plate() -> String:
	return "RECRUIT"


static func graffiti(corp: String) -> Array:
	var c := corp
	if c.is_empty():
		c = "CORP"
	return [c, c, c]


static func scratch_word() -> String:
	return "LISTEN"
