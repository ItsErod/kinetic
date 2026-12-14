extends SceneTree
## Runs Duet's unit test files in tests/unit (RefCounted scripts with test_* methods that return true), the same way
## tests/run_tests.gd does on the integrator branch, so the duet gate covers them.
## Run: godot --headless --path godot -s res://tests/duet/test_duet_units.gd (exits 0 on pass).

const FILES: Array[String] = ["test_tablet_ui_shell.gd", "test_game_flow.gd", "test_play_flow.gd", "test_tablet_ingame.gd", "test_tablet_page_wiring.gd", "test_visor_hud.gd", "test_settings_store.gd", "test_slot_card.gd", "test_page_settings_controls.gd", "test_page_leaderboards.gd", "test_page_objectives.gd", "test_quality_presets.gd"]


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var passed := 0
	var failed := 0
	for f in FILES:
		var path := "res://tests/unit/" + f
		if not ResourceLoader.exists(path):
			continue
		var s: Script = load(path)
		var obj: Object = s.new() if s != null else null
		if obj == null:
			failed += 1
			print("FAIL " + f + " (load)")
			continue
		for m in obj.get_method_list():
			var n := str(m["name"])
			if not n.begins_with("test_"):
				continue
			if obj.call(n) == true:
				passed += 1
			else:
				failed += 1
				print("FAIL " + f + " " + n)
		await process_frame
	await process_frame
	if failed == 0:
		print("PASS test_duet_units (" + str(passed) + " tests)")
		quit(0)
	else:
		print("FAILED test_duet_units: " + str(failed) + " failed, " + str(passed) + " passed")
		quit(1)
