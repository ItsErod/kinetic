## Autoload-free pure data: static corp lore for KINETIC M5.
extends RefCounted


static func corps() -> Array:
	return [
		{
			"id": "kestrel",
			"name": "Kestrel Dynamics",
			"short": "Kestrel",
			"colour": Color("#E3262E"),
			"commander": "Cmdr. Vex",
			"slogan": "Strike first. Strike clean.",
			"playable": true,
		},
		{
			"id": "bastion",
			"name": "Bastion Forge",
			"short": "Bastion",
			"colour": Color("#2E7DFF"),
			"commander": "Cmdr. Hale",
			"slogan": "Hold the line. Hold the sky.",
			"playable": true,
		},
		{
			"id": "remnant",
			"name": "The Remnant",
			"short": "Remnant",
			"colour": Color("#F2F2EE"),
			"commander": "",
			"slogan": "We were here. We remain.",
			"playable": false,
		},
	]


static func get_corp(id: String) -> Dictionary:
	for c in corps():
		if c.get("id", "") == id:
			return c
	return {}


static func colour_of(id: String) -> Color:
	var c: Dictionary = get_corp(id)
	if c.has("colour"):
		return c["colour"]
	return Color.WHITE
