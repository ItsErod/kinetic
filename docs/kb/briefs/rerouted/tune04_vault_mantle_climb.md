# Rerouted job tune04_vault_mantle_climb

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Vault, mantle and wall climb tuning. Vault: low obstacles up to 1.2 m crossed without losing speed, 0.35 s animation window. Mantle: ledges up to 2.4 m, pull up in 0.5 s with a speed carry of 70 percent. Wall climb: faces up to 5 m high, climb up to 1.2 s then mantle over the top, ledge detection with a ray fan so it never grabs through geometry. Make sure shooting is allowed during a vault but not while hanging or pulling up (Ethan: shoot during most moves, not climbs). Values go through movement_tuning.gd, add unit tests for the height thresholds. Commit message starts with tune04.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).


MERGED FROM THE LORE BOARD (Dec 14 2026, the lore job c122 is dropped as duplicate of this one): If no wall climb ability exists yet, create it as c122 describes (godot/scripts/player/abilities/wallclimb.gd) as part of this job. Job c123 (shoot rules) runs after this one.

--- c122_move_wall_climb brief (from docs/kb/briefs/lore-movement-gunplay.md) ---
### c122_move_wall_climb: Wall climb ability

Ethan priority: P2 movement (lore)
Main file: `godot/scripts/player/abilities/wallclimb.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c120

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. New ability: when the player faces a wall surface in group wallclimb (or any steep surface when the setting allows) within CLIMB_REACH and holds jump while moving forward, they climb up at CLIMB_SPEED for at most CLIMB_MAX_TIME, ending with a short pull over a lip if one exists, otherwise a small wall kick. Weapons cannot fire during the climb (see c123). Emits wall_climb_started(runner) and wall_climb_ended(runner, meters) on the game_events group. Joins the chain from c121 when it exists. Smallest possible hook in player.gd.

Acceptance: Headless test of the pure maths (reach, time cap) passes, gate passes, sm109 surfaces use the group wallclimb.

