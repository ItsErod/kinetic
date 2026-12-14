# Rerouted job tune03_slide_wallrun

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Slide and wall run tuning. Slide: starts at sprint, lasts up to 1.1 s on flat ground with friction decay, can be cancelled by jump, keeps a lowered capsule, works downhill with extra speed, can shoot during the slide. Wall run: attach when moving along a wall at 6 m/s or more, runs up to 2.0 s with a slow gravity ramp, jump off with a push away from the wall and forward, camera tilts about 12 degrees, can shoot during the wall run, a different wall can be chained. Wire the numbers through movement_tuning.gd, keep the existing wall run arc visual effect job compatible. Add unit tests for entry and exit conditions. Commit message starts with tune03.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).
