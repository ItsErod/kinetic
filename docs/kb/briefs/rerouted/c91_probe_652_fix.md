# Rerouted job c91_probe_652_fix

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

PROBE FIX JOB for build 0.2.0-dev.652: average frame time rose 14.4 percent versus 0.2.0-dev.649.

Log excerpt (new or crash related lines):
(no error lines, see the crash note)

Last lines of the boot log:
Godot Engine v4.8.stable.official.6b1d9928d - https://godotengine.org
Vulkan 1.4.357 - Forward+ - Using Device #0: NVIDIA - NVIDIA GeForce RTX 5080

Movie Maker mode enabled, recording movie in 1920Ã-1080 @ 10 FPS...
quiet mode on
KINETIC main ready, parts: 52
[data_shards] placed 12
[jump_pads] placed 4/4
[updraft_fans] placed 4/4
[crumble_platforms] placed 6/6

Find the commit range 0.2.0-dev.649 to 0.2.0-dev.652 (see its version.txt changes), fix the cause with the smallest edit, and keep the gate passing. Never use the em dash character. Never open the Godot editor, only the headless test commands from the instructions.
