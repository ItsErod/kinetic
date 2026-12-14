# Rerouted job tune01_base_run

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Movement tuning, base run. Ethan wants Titanfall pace, faster than Mirror's Edge. Set the base sprint speed in godot/scripts/player (find the speed constants, expose them in one place: godot/scripts/player/movement_tuning.gd, a Resource or const dictionary every movement script reads) to about 9.5 m/s walk-run, 12 m/s sprint with acceleration reaching sprint in 0.35 s and ground friction low enough to keep momentum, air control 0.65, jump height 1.5 m with a snappy fall (gravity 1.4x on the way down). Keep every value named and commented with the intended feel so Ethan can tweak after playtesting. Add test godot/tests/unit/test_movement_tuning.gd that asserts the ranges. Commit message starts with tune01.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).


MERGED FROM THE LORE BOARD (Dec 14 2026, the lore job c120 is dropped as duplicate of this one): Where the numbers in the lore targets table differ from this brief, the lore numbers win. When M5413 (godot/scripts/data/movement_targets.gd) is merged, read the targets from it; otherwise copy them as named consts. If godot/scripts/tuning.gd already holds movement values, keep one source of truth (movement_tuning.gd reads or replaces those keys, smallest change).

--- c120_move_titanfall_pace brief (from docs/kb/briefs/lore-movement-gunplay.md) ---
### c120_move_titanfall_pace: Titanfall pace retune of base movement

Ethan priority: P2 movement (lore)
Main file: `godot/scripts/tuning.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. Edit the existing consts in godot/scripts/tuning.gd (you may edit this file for this job): raise SPRINT_SPEED, GROUND_ACCEL, AIR_ACCEL, JUMP_SPEED and the wall run consts to the first-try values in the targets table, keep every other value, add a comment line per changed const with the old value. Run the gate, then the headless playtest route. Do not change any ability script in this job.

Acceptance: Gate passes, playtest route prints PLAYTEST OK, commit lists old and new values.

