# Rerouted job a00_M5050_feedback_capture_f9

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/scripts/debug/feedback_capture.gd
ESCALATED JOB M5050 (failed twice on the M5). Create the file godot/scripts/debug/feedback_capture.gd.
Node, group "feedback_capture". F9 (read InputEventKey keycode KEY_F9 in _unhandled_input, no input action) saves a tester feedback capture. Folder: user://feedback/<YYYYMMDD_HHMMSS>/ (use Time.get_datetime_dict_from_system, zero pad). Files: shot.png (the viewport image: get_viewport().get_texture().get_image().save_png(path); skip the screenshot in headless) and state.json with: version (ProjectSettings application/config/version, plus build_info.json sha if present), timestamp (ISO string), scene, player_position [x, y, z], player_velocity, speed, yaw_deg, pitch_deg, on_floor, anim_state (the Dictionary from the player's get_anim_state() if it has that method, converted to JSON safe values: Vector3 to arrays), health and ammo (via "x" in obj checks on the player and the first "gun" node), fps (Engine.get_frames_per_second()), nodes (OS.get_static_memory_usage? use Performance monitors object count), last_events (an Array of up to 10 recent game events: connect to the signals kill, shot_hit, slide_started, mantle_started, wall_run_started on game_events nodes and keep a ring buffer of strings with the time). Emit signal saved(path: String) when done. Rate limit: ignore F9 within 1 second. Public func capture(note: String = "") -> String returns the folder path ("" on failure) and writes the note in state.json when set. Never crash when there is no player.

PREVIOUS FAILURE: failed: parse check: SCRIPT ERROR: Parse Error: The variable type is being inferred from a Variant value, so it will be typed as Variant. (Warning treated as error.) (219s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (43s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (0s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
