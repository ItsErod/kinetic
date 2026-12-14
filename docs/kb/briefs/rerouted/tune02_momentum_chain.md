# Rerouted job tune02_momentum_chain

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

Momentum chaining. Ethan: "chain for speed". Make speed carry between moves: slide keeps entry speed plus a small boost when started at sprint, jumping out of a slide keeps 100 percent horizontal speed, a wall run adds a small speed gain while held and kicks off with the speed it had, a vault or mantle at speed keeps most speed (no stop), and a short grace window (0.25 s) after landing preserves the previous speed so bunny style chains work. Cap the chained top speed at about 20 m/s with soft falloff. All numbers live in movement_tuning.gd. Add a headless unit test that simulates the state machine through slide, jump, wallrun and checks speed never drops under the entry speed during a chain. Commit message starts with tune02.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).


MERGED FROM THE LORE BOARD (Dec 14 2026, the lore job c121 is dropped as duplicate of this one): Build the chain as the pure logic class from c121 (godot/scripts/player/abilities/momentum_chain.gd, start_move, update, reset, CHAIN_WINDOW, CHAIN_STEP, CHAIN_MAX_BONUS) and add test_momentum_chain.gd; numbers from the lore targets table win.

--- c121_move_momentum_chain brief (from docs/kb/briefs/lore-movement-gunplay.md) ---
### c121_move_momentum_chain: Momentum chain: speed carries and builds across moves

Ethan priority: P2 movement (lore)
Main file: `godot/scripts/player/abilities/momentum_chain.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c120

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. New ability helper that tracks a chain: consecutive moves (slide, slide hop, wall run exit, wall kick, vault, jump) within CHAIN_WINDOW seconds add CHAIN_STEP to a speed bonus up to CHAIN_MAX_BONUS, the bonus decays when you stop moving or hit the ground idle, and the player's speed cap is base plus bonus. Pure logic class (no scene access) with start_move(kind), update(delta, speed, on_floor) -> float bonus and reset(). Wire it with the smallest possible hook in player.gd (one call site per move event using the game_events signals from the anim state contract), nothing else in player.gd.

Acceptance: Unit test file test_momentum_chain.gd by you passes, gate passes, one line in 02-architecture.md.

