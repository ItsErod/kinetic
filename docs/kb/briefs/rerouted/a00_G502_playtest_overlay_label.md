# Rerouted job a00_G502_playtest_overlay_label

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/scripts/ui/playtest_overlay.gd
ESCALATED JOB G502 (failed twice on the M5). Create the file godot/scripts/ui/playtest_overlay.gd.
class_name PlaytestOverlay extends CanvasLayer. Shows a small top left label "PLAYTEST: <segment>" only when the node group "playtest_mode" has a node, or when the command line has --playtest. Public set_segment(name: String), set_result(name: String, ok: bool) that appends a green or red line to a short list of the last 8 results. Hidden otherwise. Plain Label nodes built in _ready. Godot 4.8 GDScript only (@onready, @export, signal.connect(callable), await, tabs for indent). Guard every optional lookup with null checks and has_method so the file parses and runs headless. One file, under 200 lines, no assets. Never write Input.mouse_mode or warp_mouse. No em dashes.

NOTE: the smaller model on the M1 failed this job twice (parse check: SCRIPT ERROR: Parse Error: Unexpected "?" in source. If you want a ternary operator, use "truthy_value if true_condition else falsy_value".). Read the error and avoid it. Godot 4 syntax only.

PREVIOUS FAILURE: failed: no code block (23s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

PREVIOUS FAILURE: failed: no code block (28s)
This is a re-brief. Write a SIMPLER and SHORTER version (under 110 lines), only use Godot 4.8 APIs you are certain about, no exotic enums, no optional extras.

Previous error: failed: no code block (28s)
RULES FOR THIS JOB: create only the file named in this job. Do NOT edit main.gd, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character. Guard everything so it works headless. Run the smoke test from the instructions when done.
