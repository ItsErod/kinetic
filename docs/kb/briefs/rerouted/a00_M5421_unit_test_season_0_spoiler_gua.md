# Rerouted job a00_M5421_unit_test_season_0_spoiler_gua

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/tests/unit/test_lore_spoiler_guard.gd
ESCALATED JOB M5421 (failed twice on the M5). Create the file godot/tests/unit/test_lore_spoiler_guard.gd.
### M5421_test_lore_spoiler_guard: Unit test: Season 0 spoiler guard and em dash guard

Ethan priority: P11 docs (lore)
Main file: `godot/tests/unit/test_lore_spoiler_guard.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5401 to M5409

Unit test file read by tests/run_tests.gd: extends RefCounted, every method named test_* takes no arguments and returns a bool. If the target script does not exist (FileAccess.file_exists on the res:// path), print SKIP target missing and return true. 4 to 8 test methods. Target: all text in godot/scripts/data/lore/*.gd. Checks: no em dash character (U+2014) and no en dash (U+2013) anywhere; the words Remnant, Uplink, Sato and Halcyon do not appear in normal ARGUS categories (only the glitch category may contain Halcyon); the words Remnant and Uplink do not appear in any log, loading line, signage, screen or codex text; the phrase 'trained Task Force Halcyon' does not appear anywhere. Print the offending id on failure.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

If a file named in Depends on is not merged yet, guard with ResourceLoader.exists and fall back to built in defaults so the script still parses and runs headless.

PREVIOUS FAILURE: failed: no code block (22s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (27s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (0s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
