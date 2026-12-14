extends SceneTree
## Headless check for docs/duet-handoff.md: every Duet script is listed, exists, loads and has a self test,
## and the doc has its PARTS and known gaps sections and no em dashes.
## Run: godot --headless --path godot -s res://tests/duet/test_duet_handoff.gd (exits 0 on pass).

const SCRIPTS: Array[String] = [
	"scripts/game/team_manager.gd",
	"scripts/game/spawn_system.gd",
	"scripts/game/mode_tdm.gd",
	"scripts/ai/range_bot.gd",
	"scripts/save/profile_store.gd",
	"scripts/save/stats_tracker.gd",
	"scripts/online/leaderboard_client.gd",
	"scripts/game/ghost_replay.gd",
	"scripts/game/ping_system.gd",
	"scripts/fx/team_light_rig.gd",
	"scripts/tablet/page_loadout.gd",
	"scripts/tablet/page_stats.gd",
	"scripts/tablet/page_map.gd",
	"scripts/fx/nanobot_assembly.gd",
	"scripts/hub/neon_signs.gd",
	"scripts/ai/bot_nav.gd",
	"scripts/match/team_score_banner.gd",
	"scripts/net/leaderboard_mock.gd",
]

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	var doc := FileAccess.get_file_as_string("res://docs/duet-handoff.md")
	check(doc != "", "handoff doc exists")
	check(doc.contains("## How Duet scripts plug in"), "PARTS section")
	check(doc.contains("## Known gaps"), "known gaps section")
	check(not doc.contains(String.chr(0x2014)), "no em dashes in the doc")
	for s in SCRIPTS:
		check(doc.contains(s), "doc lists " + s)
		var path := "res://" + s
		check(ResourceLoader.exists(path), "script exists: " + s)
		var script: Script = load(path)
		check(script != null and script.can_instantiate(), "script loads: " + s)
		check(ResourceLoader.exists("res://tests/duet/test_%s.gd" % s.get_file().get_basename()), "self test for " + s)
		check(FileAccess.get_file_as_string(path).contains("Wiring:"), "wiring note in " + s)
	# Every PARTS suggestion in the doc must point at a real file.
	var rx := RegEx.create_from_string("\"(res://scripts/[a-z_/]+\\.gd)\"")
	var found := 0
	for m in rx.search_all(doc):
		found += 1
		check(ResourceLoader.exists(m.get_string(1)), "PARTS suggestion exists: " + m.get_string(1))
	check(found >= 8, "PARTS suggestions listed, found %d" % found)
	if failures == 0:
		print("TEST OK duet_handoff")
	quit(0 if failures == 0 else 1)
