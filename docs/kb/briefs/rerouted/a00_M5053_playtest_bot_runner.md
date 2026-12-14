# Rerouted job a00_M5053_playtest_bot_runner

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/scripts/debug/playtest_runner.gd
ESCALATED JOB M5053 (failed twice on the M5). Create the file godot/scripts/debug/playtest_runner.gd.
Node, group "playtest_runner". A scripted playtest bot that drives the real player through the hub. Starts only when the user arg --playtest is present (OS.get_cmdline_user_args()); otherwise it frees itself. Route: an Array of step dictionaries loaded from the file named by --route=<path> (default res://tests/routes/hub_route.json), each step {"t": seconds from start, "dur": seconds, "press": ["move_forward", "jump", ...], "yaw_deg": optional absolute yaw to look at over 0.2 s, "pitch_deg": optional, "note": optional}. If the route file is missing use a built-in route: look forward, sprint forward 4 s, jump, slide (crouch while sprinting) 1 s, sprint 3 s, fire 12 shots at 0.2 s apart, reload, sprint to the right 3 s. Apply input with Input.action_press and Input.action_release each step and set the player yaw and head pitch directly (first node in group "player" and its "head" property) to avoid mouse events. Track metrics: distance travelled, max speed, steps done, script errors cannot be read so skip. At the end, release everything, print "PLAYTEST OK steps=N distance=D maxspeed=S" when the player moved at least 10 m and reached at least 80 percent of steps, else "PLAYTEST FAIL reason=...", emit signal finished(ok: bool), expose step_index and step_count for overlays, and call get_tree().quit(0 or 1) only when --playtest-quit is also present. Also replay a recording: if --replay=<path> is present and godot/scripts/debug/input_recorder.gd exists, instantiate it, load_from and start_replay. Hard timeout 60 s of game time.

PREVIOUS FAILURE: failed: no code block (38s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (0s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (28s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
