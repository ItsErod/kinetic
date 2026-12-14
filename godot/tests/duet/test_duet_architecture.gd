extends SceneTree
## Headless check for docs/duet-architecture.md: every duet script has a section, exists and loads.
## Run: godot --headless --path godot -s res://tests/duet/test_duet_architecture.gd (exits 0 on pass).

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
]

var failures := 0


func check(cond: bool, what: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: " + what)


func _initialize() -> void:
	var doc := FileAccess.get_file_as_string("res://docs/duet-architecture.md")
	check(doc != "", "architecture doc exists")
	for s in SCRIPTS:
		check(doc.contains("## " + s), "doc has a section for " + s)
		var path := "res://" + s
		check(ResourceLoader.exists(path), "script exists: " + s)
		var script: Script = load(path)
		check(script != null and script.can_instantiate(), "script loads: " + s)
		var test := "res://tests/duet/test_%s.gd" % s.get_file().get_basename()
		check(ResourceLoader.exists(test), "self test exists for " + s)
		var src := FileAccess.get_file_as_string(path)
		check(src.contains("Wiring:"), "wiring note at the top of " + s)
	if failures == 0:
		print("TEST OK duet_architecture")
		quit(0)
	else:
		print("TEST FAIL duet_architecture: %d" % failures)
		quit(1)
