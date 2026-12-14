# Rerouted job a00_G963_carbine_tuning_helper

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/scripts/weapons/carbine_tuning_helper.gd
ESCALATED JOB G963 (failed twice on the M5). Create the file godot/scripts/weapons/carbine_tuning_helper.gd.
A script to help tune the carbine weapon. Includes signals for tuning changes, exported variables for weapon stats, and groups for different tuning settings. (P4)

Previous error: parse check: Invalid argument for "connect()" function: argument 2 should be "Callable" but is "res://scripts/weapons/carbine_tuning_helper.gd". [line 46: get_tree().connect("input", self, "_on_input")] | Cannot pass a value of type "String" as "int". [line 46: get_tree().connect("input", self, "_on
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
