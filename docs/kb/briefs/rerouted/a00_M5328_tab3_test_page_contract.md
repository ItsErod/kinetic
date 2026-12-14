# Rerouted job a00_M5328_tab3_test_page_contract

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/tests/unit/test_tablet_pages_contract.gd
ESCALATED JOB M5328 (failed twice on the M5). Create the file godot/tests/unit/test_tablet_pages_contract.gd.
Write the unit test file godot/tests/unit/test_tablet_pages_contract.gd for the KINETIC Godot project. Contract: tests/run_tests.gd loads it: extends RefCounted, every method whose name starts with test_ takes no arguments and returns bool (true is pass), and may print one line on failure. Use const X = preload("res://scripts/...") for scripts under test. Only test what works without a running scene: constants, pure static functions, math, and scripts that load and .new() without a tree (free Nodes with .free()). Use ONLY members that appear in the embedded sources. Write 6 to 12 tests. Output the full file in one gdscript block.

Original brief (ignore anything about running commands or reading files, the sources are embedded):
Create godot/tests/unit/test_tablet_pages_contract.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true.
WHAT TO TEST: list godot/scripts/tablet/ with DirAccess (use dir.get_files() after list_dir_begin is NOT needed: DirAccess.open then get_files()), for every file named page_*.gd (skip .uid files) load it, instantiate it with .new(), and check that it has the property page_title and the methods refresh and handle_action, that handle_action("up") and handle_action("back") return a bool without error, and that free() works. Pages that need a tree may be added to a temporary Control child for the test and freed. One test_ method per check kind over all pages, printing the offending file name on failure.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Do not register input actions. Never use the em dash character. Guard everything so it works headless (null checks, no window needed). Do not open the Godot editor. Headless test runs only.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (18s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (29s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
