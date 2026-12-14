# Jobs moved from M5 to Duet (Dec 14, 8:15 AM ET)

Ethan took the M5 Pro to work, so its lane is paused. These 60 open M5 jobs move to Duet. Most are unit tests under godot/tests (M1 may not write tests). M5827 and M5828 had already escalated from M1. Write each file on the Duet branch, run the headless gate, and skip any whose file already exists on origin/godot-port with passing tests. No em dashes.

## M5601: Unit test: ttk_math

FILE: godot/tests/unit/test_ttk_math.gd

Write a headless unit test for res://scripts/systems/ttk_math.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5602: Unit test: flow_meter

FILE: godot/tests/unit/test_flow_meter.gd

Write a headless unit test for res://scripts/systems/flow_meter.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5603: Unit test: cooldown_manager

FILE: godot/tests/unit/test_cooldown_manager.gd

Write a headless unit test for res://scripts/systems/cooldown_manager.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5604: Unit test: object_pool

FILE: godot/tests/unit/test_object_pool.gd

Write a headless unit test for res://scripts/systems/object_pool.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5605: Unit test: spring_damper

FILE: godot/tests/unit/test_spring_damper.gd

Write a headless unit test for res://scripts/systems/spring_damper.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5606: Unit test: two_bone_ik

FILE: godot/tests/unit/test_two_bone_ik.gd

Write a headless unit test for res://scripts/systems/two_bone_ik.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5607: Unit test: locomotion_blend

FILE: godot/tests/unit/test_locomotion_blend.gd

Write a headless unit test for res://scripts/systems/locomotion_blend.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5608: Unit test: footstep_phase

FILE: godot/tests/unit/test_footstep_phase.gd

Write a headless unit test for res://scripts/systems/footstep_phase.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5609: Unit test: range_scoring

FILE: godot/tests/unit/test_range_scoring.gd

Write a headless unit test for res://scripts/systems/range_scoring.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5610: Unit test: scoreboard_data

FILE: godot/tests/unit/test_scoreboard_data.gd

Write a headless unit test for res://scripts/systems/scoreboard_data.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5611: Unit test: perf_budget

FILE: godot/tests/unit/test_perf_budget.gd

Write a headless unit test for res://scripts/systems/perf_budget.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5612: Unit test: bot_aim_model

FILE: godot/tests/unit/test_bot_aim_model.gd

Write a headless unit test for res://scripts/systems/bot_aim_model.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5613: Unit test: bot_callsigns

FILE: godot/tests/unit/test_bot_callsigns.gd

Write a headless unit test for res://scripts/systems/bot_callsigns.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5614: Unit test: cover_scoring

FILE: godot/tests/unit/test_cover_scoring.gd

Write a headless unit test for res://scripts/systems/cover_scoring.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5615: Unit test: checkpoint_tracker

FILE: godot/tests/unit/test_checkpoint_tracker.gd

Write a headless unit test for res://scripts/systems/checkpoint_tracker.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5616: Unit test: config_persistence

FILE: godot/tests/unit/test_config_persistence.gd

Write a headless unit test for res://scripts/systems/config_persistence.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5617: Unit test: localization_table

FILE: godot/tests/unit/test_localization_table.gd

Write a headless unit test for res://scripts/systems/localization_table.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5618: Unit test: minimap_provider

FILE: godot/tests/unit/test_minimap_provider.gd

Write a headless unit test for res://scripts/systems/minimap_provider.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5619: Unit test: interaction_prompt

FILE: godot/tests/unit/test_interaction_prompt.gd

Write a headless unit test for res://scripts/systems/interaction_prompt.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5620: Unit test: feedback_schema

FILE: godot/tests/unit/test_feedback_schema.gd

Write a headless unit test for res://scripts/systems/feedback_schema.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5621: Unit test: bot_parkour_planner

FILE: godot/tests/unit/test_bot_parkour_planner.gd

Write a headless unit test for res://scripts/systems/bot_parkour_planner.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5622: Unit test: math_util

FILE: godot/tests/unit/test_math_util.gd

Write a headless unit test for res://scripts/util/math_util.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5623: Unit test: timer_util

FILE: godot/tests/unit/test_timer_util.gd

Write a headless unit test for res://scripts/util/timer_util.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5624: Unit test: damage_types

FILE: godot/tests/unit/test_damage_types.gd

Write a headless unit test for res://scripts/combat/damage_types.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5625: Unit test: health_component

FILE: godot/tests/unit/test_health_component.gd

Write a headless unit test for res://scripts/combat/health_component.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5626: Unit test: killstreak_tracker

FILE: godot/tests/unit/test_killstreak_tracker.gd

Write a headless unit test for res://scripts/match/killstreak_tracker.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5627: Unit test: match_results

FILE: godot/tests/unit/test_match_results.gd

Write a headless unit test for res://scripts/match/match_results.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5628: Unit test: match_state

FILE: godot/tests/unit/test_match_state.gd

Write a headless unit test for res://scripts/match/match_state.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5629: Unit test: killcam_stub

FILE: godot/tests/unit/test_killcam_stub.gd

Write a headless unit test for res://scripts/match/killcam_stub.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5630: Unit test: tdm_match_flow

FILE: godot/tests/unit/test_tdm_match_flow.gd

Write a headless unit test for res://scripts/match/tdm_match_flow.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5631: Unit test: recoil_pattern

FILE: godot/tests/unit/test_recoil_pattern.gd

Write a headless unit test for res://scripts/data/recoil_pattern.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5632: Unit test: weapon_stats

FILE: godot/tests/unit/test_weapon_stats.gd

Write a headless unit test for res://scripts/data/weapon_stats.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5633: Unit test: weapon_profiles

FILE: godot/tests/unit/test_weapon_profiles.gd

Write a headless unit test for res://scripts/data/weapon_profiles.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5634: Unit test: range_challenges

FILE: godot/tests/unit/test_range_challenges.gd

Write a headless unit test for res://scripts/data/range_challenges.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5635: Unit test: range_challenge_data

FILE: godot/tests/unit/test_range_challenge_data.gd

Write a headless unit test for res://scripts/data/range_challenge_data.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5636: Unit test: movement_targets

FILE: godot/tests/unit/test_movement_targets.gd

Write a headless unit test for res://scripts/data/movement_targets.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5637: Unit test: team_side_light_config

FILE: godot/tests/unit/test_team_side_light_config.gd

Write a headless unit test for res://scripts/data/team_side_light_config.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5638: Unit test: map01_layout

FILE: godot/tests/unit/test_map01_layout.gd

Write a headless unit test for res://scripts/data/maps/map01_layout.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5639: Unit test: carbine_stats

FILE: godot/tests/unit/test_carbine_stats.gd

Write a headless unit test for res://scripts/weapons/carbine_stats.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5640: Unit test: sfx_recipes

FILE: godot/tests/unit/test_sfx_recipes.gd

Write a headless unit test for res://scripts/audio/sfx_recipes.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5641: Unit test: footstep_surfaces

FILE: godot/tests/unit/test_footstep_surfaces.gd

Write a headless unit test for res://scripts/audio/footstep_surfaces.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5642: Unit test: audio_buses

FILE: godot/tests/unit/test_audio_buses.gd

Write a headless unit test for res://scripts/audio/audio_buses.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5643: Unit test: screen_shake

FILE: godot/tests/unit/test_screen_shake.gd

Write a headless unit test for res://scripts/fx/screen_shake.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5644: Unit test: camera_fov_kick

FILE: godot/tests/unit/test_camera_fov_kick.gd

Write a headless unit test for res://scripts/fx/camera_fov_kick.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5645: Unit test: jump_pad

FILE: godot/tests/unit/test_jump_pad.gd

Write a headless unit test for res://scripts/props/jump_pad.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5646: Unit test: zipline

FILE: godot/tests/unit/test_zipline.gd

Write a headless unit test for res://scripts/props/zipline.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5647: Unit test: sliding_door

FILE: godot/tests/unit/test_sliding_door.gd

Write a headless unit test for res://scripts/props/sliding_door.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5648: Unit test: ammo_pickup

FILE: godot/tests/unit/test_ammo_pickup.gd

Write a headless unit test for res://scripts/props/ammo_pickup.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5649: Unit test: glass_pane

FILE: godot/tests/unit/test_glass_pane.gd

Write a headless unit test for res://scripts/props/glass_pane.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5650: Unit test: emissive_materials

FILE: godot/tests/unit/test_emissive_materials.gd

Write a headless unit test for res://scripts/visual/emissive_materials.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5651: Unit test: team_trim

FILE: godot/tests/unit/test_team_trim.gd

Write a headless unit test for res://scripts/visual/team_trim.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5652: Unit test: visual_effects_presets

FILE: godot/tests/unit/test_visual_effects_presets.gd

Write a headless unit test for res://scripts/visual/visual_effects_presets.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5653: Unit test: trigger_volume

FILE: godot/tests/unit/test_trigger_volume.gd

Write a headless unit test for res://scripts/world/trigger_volume.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5654: Unit test: argus_announcer

FILE: godot/tests/unit/test_argus_announcer.gd

Write a headless unit test for res://scripts/systems/argus_announcer.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5655: Unit test: argus_glitch_event

FILE: godot/tests/unit/test_argus_glitch_event.gd

Write a headless unit test for res://scripts/systems/argus_glitch_event.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5656: Unit test: player_feedback_schema

FILE: godot/tests/unit/test_player_feedback_schema.gd

Write a headless unit test for res://scripts/systems/player_feedback_schema.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5657: Unit test: bot_feedback_schema

FILE: godot/tests/unit/test_bot_feedback_schema.gd

Write a headless unit test for res://scripts/systems/bot_feedback_schema.gd (source embedded below, use only members that exist there). Convention used by godot/tests/run_tests.gd: the file extends RefCounted, has no _init side effects, and every test is a func named test_something() -> bool that returns true on pass and false on failure (never assert or quit). Write 6 to 10 test funcs covering normal values, edge values (zero, negative, empty, max) and state changes. If the code under test needs nodes, create them with Node.new() or Node3D.new() inside the test and free them at the end; avoid anything that needs a window. If a member does not exist, skip that test rather than guess. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

## M5813: rp06: wet surface shader (condensation, leaks, washed concrete)

FILE: godot/shaders/wet_surface.gdshader

Create godot/shaders/wet_surface.gdshader (shader_type spatial; render_mode world_vertex_coords is NOT used). Triplanar world-space wetness on a PBR surface for a grim hazy overcast facility, no rain. Uniforms: albedo_tex (source_color, hint_default_white), orm_tex (hint_default_white), normal_tex (hint_normal), mask_tex (hint_default_black, RGB mask map: R wetness bias, G grime, B edge wear), albedo_tint (source_color, default white), tile_meters 4.0, wet_coverage 0.35 (0 to 1), wet_darken 0.62, wet_roughness 0.18, wet_specular 0.5, grime_strength 0.5, wear_strength 0.4, normal_strength 1.0, wet_scale 0.35 (noise scale), puddle_height -0.5 and puddle_band 0.05 (floor puddles by world Y below puddle_height + puddle_band). Do triplanar sampling of albedo, orm (R ao, G roughness, B metallic) and normal using world position and normal divided by tile_meters (blend weights from abs(normal)^4 normalised). Wetness = clamp(noise(world.xz * wet_scale) + mask.r - (1.0 - wet_coverage), 0, 1) smoothstepped, plus 1.0 inside the puddle band; wet areas multiply ALBEDO by wet_darken, set ROUGHNESS to mix(base, wet_roughness, wet), SPECULAR to wet_specular, never metallic above 0.1 and never roughness below 0.08. Grime darkens albedo by mask.g * grime_strength toward brown-grey (0.20,0.18,0.15); edge wear lightens by mask.b * wear_strength toward (0.55,0.55,0.55) and raises roughness. Cheap value noise function in the shader (hash based). No colors other than greys and browns. Put a short comment block at the top listing the uniforms. Keep under 140 lines. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. Never write Input.mouse_mode or warp_mouse. No em dashes, plain ASCII. Look rules: docs/kb/specs/render-photoreal-4k.md on the kb branch (grim hazy overcast daytime, NO neon: no magenta, cyan or purple light, no rain, no skyline; red and blue team light is the only saturated color).

## M5827: rp03: tablet Graphics page render preset toggle row

FILE: godot/scripts/tablet/page_settings_graphics.gd

Edit ONLY godot/scripts/tablet/page_settings_graphics.gd, smallest change. Add one new row at the top of the existing rows list, label "RENDER PRESET", value cycles between "MAX QUALITY 4K" and "COMPETITIVE" using the same row, selection and value drawing code the other rows already use (copy how WINDOW MODE cycles). When the value changes call, null safe: var applier = get_tree().get_first_node_in_group("render_preset"); if applier != null and applier.has_method("apply"): applier.apply("max4k") or applier.apply("competitive"). Read the initial value from applier.current when the node exists, else "MAX QUALITY 4K". Do not touch other rows, other files or the theme. No cyan light spill: reuse the page colors that already exist. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. Never write Input.mouse_mode or warp_mouse. No em dashes, plain ASCII. Look rules: docs/kb/specs/render-photoreal-4k.md on the kb branch (grim hazy overcast daytime, NO neon: no magenta, cyan or purple light, no rain, no skyline; red and blue team light is the only saturated color).

NOTE: the smaller model on the M1 failed this job twice (parse check: SCRIPT ERROR: Parse Error: Expected closing ")" after call arguments.). Read the error and avoid it. Godot 4 syntax only.

## M5828: Minimal crosshair dot

FILE: godot/scripts/ui/crosshair_dot.gd

class_name CrosshairDot extends Control. Draws a 3 px off white dot with a 1 px dark outline at the screen centre in _draw, grows to 6 px for 0.08 s on a public pulse() call (hit confirm) then eases back. Exports dot_color, hit_color Color(1.0,0.25,0.2). mouse_filter ignore. This is the only always-on screen HUD element for the minimal HUD. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

NOTE: the smaller model on the M1 failed this job twice (parse check: Member "size" redefined (original in native class 'Control') [line 6: var size: float = 3.0]). Read the error and avoid it. Godot 4 syntax only.

