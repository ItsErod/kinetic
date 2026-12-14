## Autoload or static data: facility screen text for KINETIC M5 lore screens.
extends RefCounted


static func slogans(corp: String) -> Array:
	match corp:
		"kestrel":
			return [
				"Kestrel Dynamics: Precision in Every Frame.",
				"Your Safety Is Our Mission.",
				"Built for the Long Watch.",
			]
		"bastion":
			return [
				"Bastion Systems: Hold the Line.",
				"Stability Is Strength.",
				"Endure. Adapt. Prevail.",
			]
		"nfr":
			return [
				"NFR: The Signal Continues.",
				"Compliance Is Care.",
				"Your Data Is Our Future.",
			]
		_:
			return []


static func scoreboard_headers() -> Dictionary:
	return {
		"normal": "MATCH SCOREBOARD",
		"idle": "AWAITING OPERATORS",
		"glitch": "SIGNAL LOST",
	}


static func glitch_designation(index: int) -> String:
	var xx := 10 + (index % 80)
	return "NFR-H-0" + str(xx)


static func propaganda_lines(corp: String) -> Array:
	match corp:
		"kestrel":
			return [
				"Kestrel Dynamics keeps the facility running.",
				"Report anomalies to your supervisor.",
				"Gratitude is the best reward.",
			]
		"bastion":
			return [
				"Bastion Systems protects the perimeter.",
				"Stay in your assigned zone.",
				"Discipline keeps us safe.",
			]
		"nfr":
			return [
				"NFR monitors all activity.",
				"Your cooperation is appreciated.",
				"Deviation will be noted.",
			]
		_:
			return []
