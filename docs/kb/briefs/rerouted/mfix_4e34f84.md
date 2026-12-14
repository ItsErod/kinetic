# Rerouted job mfix_4e34f84

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/ (any file needed to make the gate pass)
Merge lane fix job. Commit 4e34f84 from origin/godot-duet ('conflict c55: in game tablet part (inbox M15)') could not be merged into godot-port because: godot-duet conflict c55: in game tablet part (inbox M15)
Do this on your branch: git cherry-pick -x 4e34f84884c9f595b117e7d7556ef8145f7942a4 (resolve conflicts keeping the intent of the commit), then change the smallest amount of code so godot/tools/gate.ps1 passes (headless import and script parse must show no Parse Error or SCRIPT ERROR). Commit with a message starting mfix. The merge lane will pick your commit up and merge it. Do not edit tests to hide a real bug. Bugs found in builds are top priority.
