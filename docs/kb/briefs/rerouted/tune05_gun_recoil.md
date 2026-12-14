# Rerouted job tune05_gun_recoil

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Gunplay feel. Light arcade recoil: small vertical kick of about 0.6 degrees per shot for the carbine with a gentle upward drift that recovers in 0.25 s, tiny horizontal random of 0.15 degrees, no heavy screen shake, tight hip spread that widens by movement speed (slide and wall run keep it moderate), aim down sights halves it. Fully procedural, no animation clips: drive weapon visual kick (back 1.5 cm, pitch 1.2 degrees, recovery with a spring), muzzle flash light flicker 30 ms, and a tiny camera punch. Expose everything in godot/scripts/weapons/gun_tuning.gd (a Resource or const dictionary). Test that recoil recovers to zero and spread stays inside its caps. Commit message starts with tune05.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).


MERGED FROM THE LORE BOARD (Dec 14 2026, the lore job c125 is dropped as duplicate of this one): Recoil numbers from c125 and the lore targets table win over this brief where they differ. Use M5414 ttk_math.gd when merged.

--- c125_gun_recoil_ttk brief (from docs/kb/briefs/lore-movement-gunplay.md) ---
### c125_gun_recoil_ttk: Light arcade recoil and medium TTK retune

Ethan priority: P4 carbine (lore)
Main file: `godot/scripts/tuning.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c120

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. Retune the carbine consts for light arcade recoil and a medium Titanfall-like time to kill using the targets table: scale RECOIL_PATTERN pitch and the view kick consts, set GUN_DAMAGE so a body TTK is about 0.5 s at 720 rpm against 100 health with regeneration, headshot multiplier small (1.5). Update the unit tests for weapon data if they pin the old numbers. Gate and tests pass.

Acceptance: TTK calculation printed in the commit message for body and head shots.

