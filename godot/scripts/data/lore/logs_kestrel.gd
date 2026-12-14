## Autoload or direct script reference; pure data, no scene access.
extends RefCounted


static func entries() -> Array:
	return [
		{
			"id": "kestrel_01",
			"collection": "kestrel",
			"title": "First Boot",
			"author": "E. Kestrel",
			"date": "2147-03-12",
			"body": "The tablet hums to life. I can see the grid, the teams, the score. It is quiet in here, but the match is not. I am ready.",
			"unlock": "first_boot",
		},
		{
			"id": "kestrel_02",
			"collection": "kestrel",
			"title": "Match Five",
			"author": "E. Kestrel",
			"date": "2147-03-14",
			"body": "Five matches in. The red team is faster, but the blue team is smarter. I am learning the rhythm of the field.",
			"unlock": "match_5",
		},
		{
			"id": "kestrel_03",
			"collection": "kestrel",
			"title": "Match Ten",
			"author": "E. Kestrel",
			"date": "2147-03-18",
			"body": "Ten matches. The data is clear now. Every player has a pattern. I can predict their moves before they make them.",
			"unlock": "match_10",
		},
		{
			"id": "kestrel_04",
			"collection": "kestrel",
			"title": "Match Fifteen",
			"author": "E. Kestrel",
			"date": "2147-03-22",
			"body": "Fifteen matches. The hub is getting crowded. I see faces I recognize from the training logs. They are not bots.",
			"unlock": "match_15",
		},
		{
			"id": "kestrel_05",
			"collection": "kestrel",
			"title": "Match Twenty",
			"author": "E. Kestrel",
			"date": "2147-03-26",
			"body": "Twenty matches. The score is irrelevant. I am not here to win. I am here to understand.",
			"unlock": "match_20",
		},
	]


static func get_entry(id: String) -> Dictionary:
	for entry in entries():
		if entry["id"] == id:
			return entry
	return {}


static func count() -> int:
	return entries().size()
