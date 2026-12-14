# Rerouted job a00_G402_hub_signage_label3d_helper

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/scripts/hub/hub_signage_label.gd
ESCALATED JOB G402 (failed twice on the M5). Create the file godot/scripts/hub/hub_signage_label.gd.
### G402_hub_signage_label3d: Hub signage Label3D helper

Ethan priority: P6 look (lore)
Main file: `godot/scripts/hub/hub_signage_label.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5406

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Node3D that shows a sign using Label3D with a stencil style look (white text, slightly rough, a thin dark backing quad): exports place (String), corp (String); in _ready reads hub_signage.gd for_place(place, corp). Static func make(place, corp, pos, rot) -> Node3D for code built hubs. Font size scaled by sign width, text never blurry (pixel size small, double sided off).

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

If a file named in Depends on is not merged yet, guard with ResourceLoader.exists and fall back to built in defaults so the script still parses and runs headless.

NOTE: the smaller model on the M1 failed this job twice (parse check: SCRIPT ERROR: Parse Error: Could not find type "Quat" in the current scope. | SCRIPT ERROR: Parse Error: Function "warn_print()" not found in base self. | SCRIPT ERROR: Parse Error: Preload file "res://docs/kb/hub_signage.gd" does not exist. | SCRIPT ERROR: Parse Error: Function "deg2ra). Read the error and avoid it. Godot 4 syntax only.

PREVIOUS FAILURE: failed: parse check: SCRIPT ERROR: Parse Error: Preload file "res://godot/scripts/hub/hub_signage_label.gd" does not exist. (248s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (23s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (31s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
