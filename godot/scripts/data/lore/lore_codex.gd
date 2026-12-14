## Autoload or plain script: static lore data for the tablet codex.
extends RefCounted


static func entries() -> Array:
	var list: Array = []
	list.append(_entry("place_kestrel_station", "place", "Kestrel Station",
		"Kestrel Station is a mid-orbit relay and refit yard. It is the first stop after the loading dock and the last place most crews see before the hub. The station runs on borrowed power and older hardware, and its corridors smell of coolant and coffee."))
	list.append(_entry("place_loading_dock", "place", "Loading Dock",
		"The Loading Dock is where the season opens. Cargo, crew, and the first of the season's problems all arrive here. The dock is loud, lit by work lamps, and never quite finished."))
	list.append(_entry("place_hub", "place", "The Hub",
		"The Hub is the shared staging area between matches. It is where teams gather, where the tablet lives, and where the season's public information is posted. The Hub is neutral ground."))
	list.append(_entry("faction_kestrel_tactical", "faction", "Kestrel Tactical",
		"Kestrel Tactical is a private military outfit that runs contracts out of Kestrel Station. They are professional, underfunded, and careful. Their work is quiet and their losses are counted."))
	list.append(_entry("faction_bastion_security", "faction", "Bastion Security",
		"Bastion Security is a corporate security force. They guard assets, not people. Their doctrine is containment and their budget is deep. They do not negotiate."))
	list.append(_entry("faction_nfr", "faction", "NFR",
		"NFR is the old national force that most of the current contractors served in before the contracts began. It is mostly a memory now, but its training still shows in the people who came out of it."))
	list.append(_entry("term_uplink", "term", "Uplink",
		"The Uplink is the data feed that carries match data, public notices, and the codex to the tablet. It is the only channel most crews have to the season's public record."))
	list.append(_entry("term_codex", "term", "Codex",
		"The Codex is the public record of the season. It lists places, factions, terms, and the people who are publicly known. It is not a secret file. It is what the season says out loud."))
	list.append(_entry("term_relay", "term", "Relay",
		"A relay is a signal node that carries the Uplink across the station and the hub. Relays are physical, they can fail, and they are the reason the tablet sometimes lags."))
	list.append(_entry("person_dax_renner", "person", "Dax Renner",
		"Dax Renner is the commander of Kestrel Tactical. He is a former NFR soldier. He runs his unit with a steady hand and a short fuse, and he is the first name most crews learn when they ask who is in charge."))
	list.append(_entry("person_elias_crane", "person", "Elias Crane",
		"Elias Crane is the commander of Bastion Security. He is a corporate man who treats every asset like it is already gone. He is calm, he is expensive, and he does not smile."))
	return list


static func get_entry(id: String) -> Dictionary:
	for e in entries():
		if e["id"] == id:
			return e
	return {}


static func _entry(id: String, category: String, title: String, body: String) -> Dictionary:
	return {"id": id, "category": category, "title": title, "body": body}
