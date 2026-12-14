## Autoload or static data: hub signage text (M5406).
extends RefCounted


static func places() -> Array:
	return ["lobby", "armory", "medbay", "comms", "vault", "exit"]


static func for_place(place: String, corp: String) -> String:
	var p := place.strip_edges().to_lower()
	var c := corp.strip_edges().to_lower()
	match p:
		"lobby":
			if c == "red":
				return "RED: Hold the line. No retreat."
			elif c == "blue":
				return "BLUE: Push forward. No mercy."
			return "Both: This is the front. Stay sharp."
		"armory":
			if c == "red":
				return "RED: Take what you need. Leave the rest."
			elif c == "blue":
				return "BLUE: Gear is issued. Do not waste it."
			return "Both: Check your loadout before you go."
		"medbay":
			if c == "red":
				return "RED: Patch up. Then get back in."
			elif c == "blue":
				return "BLUE: Treat the wounded. Keep moving."
			return "Both: No one dies on the table. Get up."
		"comms":
			if c == "red":
				return "RED: Intel is live. Watch the feed."
			elif c == "blue":
				return "BLUE: Signals are clean. Stay on channel."
			return "Both: Comms up. Report what you see."
		"vault":
			if c == "red":
				return "RED: The prize is here. Guard it."
			elif c == "blue":
				return "BLUE: The prize is here. Take it."
			return "Both: The vault is the objective. Protect it."
		"exit":
			if c == "red":
				return "RED: Out the back. Do not stop."
			elif c == "blue":
				return "BLUE: Out the back. Do not stop."
			return "Both: Exit is open. Use it if you must."
	return ""


static func door_labels() -> Array:
	return [
		"LOBBY",
		"ARMORY",
		"MEDBAY",
		"COMMS",
		"VAULT",
		"EXIT",
	]
