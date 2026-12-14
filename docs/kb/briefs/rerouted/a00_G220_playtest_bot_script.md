# Rerouted job a00_G220_playtest_bot_script

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/scripts/ai/playtest_bot.gd
ESCALATED JOB G220 (failed twice on the M5). Create the file godot/scripts/ai/playtest_bot.gd.
Develop a script for the playtest bot that runs scripted hub routes. Define exported variables for route data and replay settings. Implement signals for when the bot starts and finishes a route. Add methods for executing the route and replaying recorded runs. Place the script in the AI folder. (P11)

NOTE: the smaller model on the M1 failed this job twice (parse check: SCRIPT ERROR: Parse Error: Invalid argument for "emit_signal()" function: argument 1 should be "StringName" but is "Signal". | SCRIPT ERROR: Parse Error: Invalid argument for "emit_signal()" function: argument 1 should be "StringName" but is "Signal". | SCRIPT ERROR: Parse Error: Invali). Read the error and avoid it. Godot 4 syntax only.

PREVIOUS FAILURE: failed: no code block (47s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (28s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
