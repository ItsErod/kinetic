# Job a00_M5839_test_player_parkour_animation_blending

Moved to Duet by the KINETIC queue audit (Dec 14, Ethan approved): this job was moved off the stopped M5 or the Strata lane. Work on branch godot-duet, same gate and rules as your other jobs. Godot only, no Blender, create only the file the job names. Skip it if its target file already exists on origin/godot-port with passing tests.

---

FILE: godot/tests/unit/test_player_parkour_animation_blending.gd
MOVED FROM M5 JOB M5839 (M5 worker stopped by Ethan Dec 14, rerouted to Astra). Create the file godot/tests/unit/test_player_parkour_animation_blending.gd.
NOTE: the source under test is NOT embedded in this brief; read it from the repo first and only use members that exist there.
Write a headless unit test for res://scripts/anim/player_parkour_animation_blending.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
