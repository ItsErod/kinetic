# Job sr_025_a00_M5321_test_frame_stats

Moved to Duet by the KINETIC queue audit (Dec 14, Ethan approved): this job was moved off the stopped M5 or the Strata lane. Work on branch godot-duet, same gate and rules as your other jobs. Godot only, no Blender, create only the file the job names. Skip it if its target file already exists on origin/godot-port with passing tests.

---

FILE: godot/tests/unit/test_frame_stats.gd
ESCALATED JOB M5321 (failed twice on the M5). Create the file godot/tests/unit/test_frame_stats.gd.
Write the unit test file godot/tests/unit/test_frame_stats.gd for the KINETIC Godot project. Contract: tests/run_tests.gd loads it: extends RefCounted, every method whose name starts with test_ takes no arguments and returns bool (true is pass), and may print one line on failure. Use const X = preload("res://scripts/...") for scripts under test. Only test what works without a running scene: constants, pure static functions, math, and scripts that load and .new() without a tree (free Nodes with .free()). Use ONLY members that appear in the embedded sources. Write 6 to 12 tests. Output the full file in one gdscript block.

Original brief (ignore anything about running commands or reading files, the sources are embedded):
Create the new unit test file godot/tests/unit/test_frame_stats.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test. Read the target script first with Get-Content and only test things that work without a running scene: constants, static functions, pure maths, and scripts that load and .new() without a tree (free Nodes you create with .free()). If the target script does not exist yet (check with FileAccess.file_exists on the res:// path), every test_ method must print "SKIP target missing" and return true. Write 4 to 8 test_ methods.
TARGET: godot/scripts/debug/frame_stats.gd
WHAT TO TEST: the script loads and .new() works without a tree; if it has a pure function to add a sample or to compute percentiles, feed it 100 samples of 16.0 ms and 3 of 80.0 ms and check avg, p95 and hitch count are as expected; saving a report writes valid JSON under user://.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Do not register input actions; read keys directly with InputEventKey (keycode) in _unhandled_input. Never use the em dash character. Guard everything so it works headless (null checks, no window needed).

PREVIOUS FAILURE: failed: no code block (29s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (28s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
