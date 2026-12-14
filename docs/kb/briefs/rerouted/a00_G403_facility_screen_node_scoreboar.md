# Rerouted job a00_G403_facility_screen_node_scoreboar

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/scripts/hub/facility_screen.gd
ESCALATED JOB G403 (failed twice on the M5). Create the file godot/scripts/hub/facility_screen.gd.
### G403_facility_screen_node: Facility screen node (scoreboard and propaganda)

Ethan priority: P6 look (lore)
Main file: `godot/scripts/hub/facility_screen.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5407

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Node3D with a SubViewport and a quad (or a MeshInstance3D surface named facility_screen) that shows one of: normal (EXERCISE IN PROGRESS, KESTREL and BASTION scores, TIME REMAINING), idle (RECRUIT EVALUATION), propaganda (rotating slogans for a corp). Methods set_mode(mode: String), set_scores(kestrel: int, bastion: int), set_time_left(s: float), set_glitch(on: bool) that swaps callsigns for NFR designations (facility_screens.gd glitch_designation) while on. Amber is reserved for the season finale: do not use amber otherwise.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

If a file named in Depends on is not merged yet, guard with ResourceLoader.exists and fall back to built in defaults so the script still parses and runs headless.

NOTE: the smaller model on the M1 failed this job twice (forbidden token Godot 3 syntax: onready var (use @onready var)). Read the error and avoid it. Godot 4 syntax only.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (345s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (29s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
