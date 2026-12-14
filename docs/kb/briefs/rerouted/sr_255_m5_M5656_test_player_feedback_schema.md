# Job sr_255_m5_M5656_test_player_feedback_schema

Moved to Duet by the KINETIC queue audit (Dec 14, Ethan approved): this job was moved off the stopped M5 or the Strata lane. Work on branch godot-duet, same gate and rules as your other jobs. Godot only, no Blender, create only the file the job names. Skip it if its target file already exists on origin/godot-port with passing tests.

---

FILE: godot/tests/unit/test_player_feedback_schema.gd
Job M5656 (Unit test: player_feedback_schema), moved from the M5 lane while Ethan has the M5 at work. One small file. Create only godot/tests/unit/test_player_feedback_schema.gd, read the script under test first and use only members that exist there, run the headless gate and tests. Commit message starts with M5656. No em dashes.

Write a headless unit test for res://scripts/systems/player_feedback_schema.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.
