# Rerouted job a00_G219_frame_time_stats_uploader

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/scripts/debug/frame_time_stats_uploader.gd
ESCALATED JOB G219 (failed twice on the M5). Create the file godot/scripts/debug/frame_time_stats_uploader.gd.
Create a script for uploading frame time stats to a remote server. Define exported variables for server URL and upload interval. Implement signals for when stats are uploaded. Add methods for collecting and sending frame time data. Place the script in the debug folder. (P10)

NOTE: the smaller model on the M1 failed this job twice (parse check: SCRIPT ERROR: Parse Error: Invalid argument for "connect()" function: argument 2 should be "Callable" but is "res://scripts/debug/frame_time_stats_uploader.gd". | SCRIPT ERROR: Parse Error: Cannot pass a value of type "String" as "int". | SCRIPT ERROR: Parse Error: Invalid argument for ). Read the error and avoid it. Godot 4 syntax only.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (0s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
