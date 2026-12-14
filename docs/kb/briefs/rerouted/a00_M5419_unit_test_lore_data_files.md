# Rerouted job a00_M5419_unit_test_lore_data_files

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/tests/unit/test_lore_data.gd
ESCALATED JOB M5419 (failed twice on the M5). Create the file godot/tests/unit/test_lore_data.gd.
### M5419_test_lore_data: Unit test: lore data files

Ethan priority: P11 docs (lore)
Main file: `godot/tests/unit/test_lore_data.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5401 to M5410

Unit test file read by tests/run_tests.gd: extends RefCounted, every method named test_* takes no arguments and returns a bool. If the target script does not exist (FileAccess.file_exists on the res:// path), print SKIP target missing and return true. 4 to 8 test methods. Target: godot/scripts/data/lore/*.gd. Checks: every data file loads, ids are unique inside each file, every log body has 3 to 6 sentences (count periods), every text is plain ASCII, every id mentioned in the argus table exists. Print the file name of any failure.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

If a file named in Depends on is not merged yet, guard with ResourceLoader.exists and fall back to built in defaults so the script still parses and runs headless.

PREVIOUS FAILURE: failed: no code block (54s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (28s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
