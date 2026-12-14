# Job sr_028_a00_M5312_test_range_targets

Moved to Duet by the KINETIC queue audit (Dec 14, Ethan approved): this job was moved off the stopped M5 or the Strata lane. Work on branch godot-duet, same gate and rules as your other jobs. Godot only, no Blender, create only the file the job names. Skip it if its target file already exists on origin/godot-port with passing tests.

---

FILE: godot/tests/unit/test_range_targets.gd
ESCALATED JOB M5312 (failed twice on the M5). Create the file godot/tests/unit/test_range_targets.gd.
Write the unit test file godot/tests/unit/test_range_targets.gd for the KINETIC Godot project. Contract: tests/run_tests.gd loads it: extends RefCounted, every method whose name starts with test_ takes no arguments and returns bool (true is pass), and may print one line on failure. Use const X = preload("res://scripts/...") for scripts under test. Only test what works without a running scene: constants, pure static functions, math, and scripts that load and .new() without a tree (free Nodes with .free()). Use ONLY members that appear in the embedded sources. Write 6 to 12 tests. Output the full file in one gdscript block.

Original brief (ignore anything about running commands or reading files, the sources are embedded):
Create the new unit test file godot/tests/unit/test_range_targets.gd. It is read by tests/run_tests.gd: extends RefCounted, every method whose name starts with test_ takes no arguments and returns a bool (true means pass), and it may print one line explaining a failure before returning false. Use preload for any script you test, for example const Tuning = preload("res://scripts/tuning.gd"). Read the scripts you test first with Get-Content and only test things that work without a running scene: constants, pure static functions, math you can recompute from Tuning values, and scripts that load and .new() without a tree (free Nodes you create with .free()). Write 4 to 8 test_ methods.
WHAT TO TEST: range target hit logic in scripts/weapons/range_targets.gd: the script loads; if it defines a target node with func hit(damage, point), create it with .new() without adding it to a tree only when that is safe, call hit and check its health or hit counter changes; otherwise test the constants it uses. Free any Node you create.
After creating the file run: & C:\Users\ethan\tools\godot\Godot_v4.8-stable_win64_console.exe --headless --quit-after 600 --path godot --script res://tests/run_tests.gd 2>&1 | Select-Object -Last 30
It must print TESTS OK and no SCRIPT ERROR or Parse Error. Then also run the smoke test from the instructions.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Do not register input actions; read keys directly with InputEventKey (keycode) in _unhandled_input. Never use the em dash character. Guard everything so it works headless (null checks, no window needed).

PREVIOUS FAILURE: failed: no code block (29s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (30s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (0s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
