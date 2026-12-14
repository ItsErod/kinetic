extends RefCounted
## KINETIC tablet page registry (rerouted job c56, inbox M16). All static.
## register_all(ui) registers every page id whose script file exists (page_<id>.gd in scripts/tablet/), so pages that
## other workers add later appear on their own. Missing ids fall back to TabletUI's placeholder page.
## Used by flow/ready_room.gd register_pages() (the ready room and the in game tablet both call it).

const DIR := "res://scripts/tablet/"
const PAGE_IDS: Array[String] = ["main_menu", "loadout", "customize", "profile", "stats", "leaderboards", "settings",
		"settings_graphics", "settings_audio", "settings_controls", "settings_hud", "map", "objectives", "scoreboard",
		"messages", "logs", "placeholder"]


static func path_for(id: String) -> String:
	return DIR + "page_" + id + ".gd"


## Ids whose page file exists right now.
static func available() -> Array[String]:
	var out: Array[String] = []
	for id in PAGE_IDS:
		if ResourceLoader.exists(path_for(id)):
			out.append(id)
	return out


## Registers every existing page on the TabletUI. Returns how many were registered.
static func register_all(ui: Object) -> int:
	if ui == null or not ui.has_method("register_page"):
		return 0
	var n := 0
	for id in available():
		ui.call("register_page", id, path_for(id))
		n += 1
	return n


static func self_test() -> bool:
	var ok := PAGE_IDS.size() == 17 and path_for("map") == "res://scripts/tablet/page_map.gd"
	for id in available():
		ok = ok and PAGE_IDS.has(id)
	return ok
