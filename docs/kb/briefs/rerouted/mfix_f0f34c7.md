# Rerouted job mfix_f0f34c7

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

FILE: godot/ (any file needed to make the gate pass)
Merge lane fix job. Commit f0f34c7 from origin/godot-duet ('conflict c56: tablet page registry, messages feed and boot settings (inbox M16)') could not be merged into godot-port because: godot-duet conflict c56: tablet page registry, messages feed and boot settings (inbox M16)
Do this on your branch: git cherry-pick -x f0f34c78902c04e426f6203c0833f696702287a2 (resolve conflicts keeping the intent of the commit), then change the smallest amount of code so godot/tools/gate.ps1 passes (headless import and script parse must show no Parse Error or SCRIPT ERROR). Commit with a message starting mfix. The merge lane will pick your commit up and merge it. Do not edit tests to hide a real bug. Bugs found in builds are top priority.
