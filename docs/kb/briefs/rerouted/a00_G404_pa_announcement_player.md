# Rerouted job a00_G404_pa_announcement_player

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/scripts/audio/pa_player.gd
ESCALATED JOB G404 (failed twice on the M5). Create the file godot/scripts/audio/pa_player.gd.
### G404_pa_announcement_player: PA announcement player

Ethan priority: P7 sound (lore)
Main file: `godot/scripts/audio/pa_player.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5401, M5411

Small self-contained node or UI script, one file, guarded against missing resources, safe headless. A Node that plays the hub PA at low volume: every 240 to 360 s picks a hub_pa line from argus_announcer (or argus_lines directly when the announcer is missing), emits line_started(id, text), and plays an AudioStreamPlayer3D if a stream for the id exists at res://assets/local/audio/argus/<id>.ogg (voice files are git-ignored and optional). With no audio file it only emits the signal and shows a subtitle through a signal for the HUD. Mute flag.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

If a file named in Depends on is not merged yet, guard with ResourceLoader.exists and fall back to built in defaults so the script still parses and runs headless.

NOTE: the smaller model on the M1 failed this job twice (parse check: SCRIPT ERROR: Parse Error: Function "warn_print()" not found in base self. | SCRIPT ERROR: Parse Error: Preloaded path must be a constant string.). Read the error and avoid it. Godot 4 syntax only.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (28s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (0s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
