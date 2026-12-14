# Movement and gunplay tuning targets

Added Dec 14, 2026 (overnight pass). Read first: [../lore/card-answers.md](../lore/card-answers.md) (Part 3, tonight's round 5 and 6), [../lore/conflicts-and-open-questions.md](../lore/conflicts-and-open-questions.md) (C1 to C4, C9 to C11).

## What Ethan decided (round 5 of 7, tonight, newest wins)

- Base running: faster, closer to Titanfall (replaces the Mirror's Edge pace of round 10).
- Momentum carries between moves and chaining moves builds speed (replaces "momentum rewards: none").
- v0.2.0 parkour that matters: wall run, slide, vault and mantle, wall climb. No grapple as a core move (it stays a gadget). No double jump at all (Ethan, Dec 14 2026, 12:59 PM: not even as a gadget). Key moves: wall run, slide, vault, mantle, ziplines, wall climb.
- Shooting works during every move except climbs and mantles.
- Light arcade recoil. Medium time to kill like Titanfall. Fall damage only on huge drops.
- Workers tune the values and Ethan playtests builds. The gaming PC runs an automated hidden playtest of every build (no mouse grab, no focus steal, pauses for fullscreen apps, RAM floor about 3.5 GB free while Ethan is away and 10 GB while he is present).
- Round 8 (Dec 14 2026, 10:14 AM ET): Ethan kept the pace: sprint 10.8 m/s, chain soft cap 17 m/s.
- Round 9 (Dec 14 2026): ledge hang is in v0.2.0 with one-handed shooting, shooting while vaulting is allowed, the grapple returns as the first gadget in v0.2.x, and climbable surfaces get subtle dull amber edge paint.
- Round 6: 240 fps target on the RTX 5080 (frame budget about 4.17 ms), minimum spec 90 fps on low (round 20).

## Targets

Every number below is a proposed first try, not a decision. Workers tune them in playtest runs and Ethan has the last word. Current values are from godot/scripts/tuning.gd on godot-port (Dec 14, 2026). Gravity is 32 m per second squared.

| Const | Now | First try | Note |
| --- | --- | --- | --- |
| SPRINT_SPEED | 9.4 | 10.8 | BASE_SPRINT_TARGET, about +15 percent |
| WALK_SPEED | 4.6 | 4.6 | unchanged |
| GROUND_ACCEL | 85.0 | 95.0 | snappier starts |
| AIR_ACCEL | 2.2 | 3.0 | more air control, Titanfall style |
| JUMP_SPEED | 7.8 | 8.2 | slightly higher hop |
| WALL_RUN_HOLD | 0.62 | 0.9 | |
| WALL_RUN_MAX | 1.7 | 2.4 | WALL_RUN_MAX_TARGET, "a few seconds then you fall" (round 10) |
| WALL_KICK_FORWARD | 9.5 | 11.0 | |
| SLIDE_BURST | 5.8 | 6.5 | |
| SLIDE_MAX_TIME | 1.7 | 2.0 | |
| MANTLE_DURATION | 0.36 | 0.32 | |
| SLIDE_HOP_MAX_SPEED | 14.0 | replaced by CHAIN_MAX_SPEED | |
| CHAIN_MAX_SPEED | n/a | 17.0 | soft cap with chaining, bonus = this minus base sprint (6.2 m/s) |
| CHAIN_WINDOW | n/a | 0.6 s | moves inside this window chain |
| CHAIN_STEP | n/a | 0.8 m/s | speed bonus added per chained move |
| chain decay | n/a | 3.0 m/s per second | bonus drains when you stop chaining |
| CLIMB_REACH | n/a | 0.9 m | |
| CLIMB_SPEED | n/a | 3.6 m/s | |
| CLIMB_MAX_TIME | n/a | 1.1 s | about 4 m of height, matching sm109 |
| FALL_SAFE_SPEED | n/a | 26 m/s | about a 10.5 m drop |
| FALL_LETHAL_SPEED | n/a | 40 m/s | about a 25 m drop; damage rises linearly between |
| PLAYER_HEALTH | n/a | 100 | with regeneration (round 5 card) |
| GUN_DAMAGE (carbine) | 25 | 15 | body shots |
| headshot multiplier | n/a | 1.5 | small (round 9 and 13) |
| TTK_BODY_TARGET | n/a | 0.50 s | 7 shots at 720 rpm, (7 - 1) * 60 / 720 |
| TTK_HEAD_TARGET | n/a | 0.33 s | 5 shots at 22.5 damage |
| RECOIL_PATTERN pitch | 1.1 to 0.4 | scale 0.65 | light arcade |
| VIEW_KICK_PITCH | 2.0 | 1.3 | |
| RECOIL_JITTER_DEG | 0.05 | 0.12 | light random recoil (round 13) |
| RECOIL_RETURN | 9.0 | 12.0 | |
| BASE_FOV and SPRINT_FOV_KICK | 95 and 8 | 95 and 10 | speed reads in the FOV |
| TARGET_FPS_5080 | uncapped | 240 | frame budget about 4.17 ms |

## Rules table: what you can do while doing what

| State | Fire | Notes |
| --- | --- | --- |
| Walk, sprint | yes | |
| Slide | yes | weapon canted about 45 degrees (vision doc) |
| Wall run | yes | |
| Jump, fall | yes | |
| Vault | yes (assumption) | not named in the answer, "climbs and mantles" are blocked. Open question 3. |
| Mantle | no | canon |
| Wall climb | no | canon |
| Ledge pull up | no | counts as a mantle |
| Tablet raised | no | canon (round 18) |

## Playtest and review

The Gaming PC runs the hidden playtest route (godot/scripts/debug/playtest_runner.gd) against every build: sprint, slide, wall run, vault, mantle, wall climb and a chain, asserting the speed gain. It launches only through the private hidden desktop, with --quiet and mouse capture disabled, pauses while a fullscreen app is in front and keeps the dynamic RAM floor (3.5 GB away, 10 GB present). Results go in the morning changelog. Ethan playtests builds himself and his notes win.

## Jobs in this file

| Job | Worker | Title |
| --- | --- | --- |
| c120_move_titanfall_pace | Astra and Claude Code (heavy lane) | Titanfall pace retune of base movement |
| c121_move_momentum_chain | Astra and Claude Code (heavy lane) | Momentum chain: speed carries and builds across moves |
| c122_move_wall_climb | Astra and Claude Code (heavy lane) | Wall climb ability |
| c123_move_shoot_rules | Astra and Claude Code (heavy lane) | Shooting allowed during moves except climbs and mantles |
| c124_move_fall_damage | Astra and Claude Code (heavy lane) | Fall damage only on huge drops |
| c125_gun_recoil_ttk | Astra and Claude Code (heavy lane) | Light arcade recoil and medium TTK retune |
| c126_playtest_move_chain | Astra and Claude Code (heavy lane) | Playtest route for the movement chain |
| M5413_move_targets_data | M5 Pro | Movement targets data (Titanfall pace) |
| M5414_gunplay_ttk_math | M5 Pro | TTK math helper |
| M5418_perf_target_240 | M5 Pro | Perf budget target for 240 fps on the 5080 |
| M5422_test_movement_targets | M5 Pro | Unit test: movement targets and TTK math |

### c120_move_titanfall_pace: Titanfall pace retune of base movement

Ethan priority: P2 movement (lore)
Main file: `godot/scripts/tuning.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. Edit the existing consts in godot/scripts/tuning.gd (you may edit this file for this job): raise SPRINT_SPEED, GROUND_ACCEL, AIR_ACCEL, JUMP_SPEED and the wall run consts to the first-try values in the targets table, keep every other value, add a comment line per changed const with the old value. Run the gate, then the headless playtest route. Do not change any ability script in this job.

Acceptance: Gate passes, playtest route prints PLAYTEST OK, commit lists old and new values.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c121_move_momentum_chain: Momentum chain: speed carries and builds across moves

Ethan priority: P2 movement (lore)
Main file: `godot/scripts/player/abilities/momentum_chain.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c120

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. New ability helper that tracks a chain: consecutive moves (slide, slide hop, wall run exit, wall kick, vault, jump) within CHAIN_WINDOW seconds add CHAIN_STEP to a speed bonus up to CHAIN_MAX_BONUS, the bonus decays when you stop moving or hit the ground idle, and the player's speed cap is base plus bonus. Pure logic class (no scene access) with start_move(kind), update(delta, speed, on_floor) -> float bonus and reset(). Wire it with the smallest possible hook in player.gd (one call site per move event using the game_events signals from the anim state contract), nothing else in player.gd.

Acceptance: Unit test file test_momentum_chain.gd by you passes, gate passes, one line in 02-architecture.md.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c122_move_wall_climb: Wall climb ability

Ethan priority: P2 movement (lore)
Main file: `godot/scripts/player/abilities/wallclimb.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c120

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. New ability: when the player faces a wall surface in group wallclimb (or any steep surface when the setting allows) within CLIMB_REACH and holds jump while moving forward, they climb up at CLIMB_SPEED for at most CLIMB_MAX_TIME, ending with a short pull over a lip if one exists, otherwise a small wall kick. Weapons cannot fire during the climb (see c123). Emits wall_climb_started(runner) and wall_climb_ended(runner, meters) on the game_events group. Joins the chain from c121 when it exists. Smallest possible hook in player.gd.

Acceptance: Headless test of the pure maths (reach, time cap) passes, gate passes, sm109 surfaces use the group wallclimb.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c123_move_shoot_rules: Shooting allowed during moves except climbs and mantles

Ethan priority: P4 carbine (lore)
Main file: `godot/scripts/weapons/gun.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c122

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. Round 5 canon: shooting works during every move except climbs and mantles. In gun.gd add a function can_fire_now() that returns false while the player is mantling or wall climbing (or has the tablet raised), and true during sprint, slide, wall run, jump, fall and vault (vault is an assumption, see the open questions). Keep the change small: one function and one call at the existing fire check. Add a short test that checks the rule table.

Acceptance: Gate passes, test passes, rule table in the commit message.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c124_move_fall_damage: Fall damage only on huge drops

Ethan priority: P2 movement (lore)
Main file: `godot/scripts/player/player.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c120

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. Landing speed below FALL_SAFE_SPEED does nothing. Between FALL_SAFE_SPEED and FALL_LETHAL_SPEED the damage rises linearly to full health. Defaults in the targets table. Add the two consts to tuning.gd in a clearly marked block. Use the existing landed(runner, impact_speed) signal if present. A roll or slide on landing halves the damage (optional if too complex, leave a TODO line in the doc, not in code).

Acceptance: Pure maths test: an 8 m drop does nothing, a 30 m drop is lethal, a 18 m drop does partial damage; gate passes.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c125_gun_recoil_ttk: Light arcade recoil and medium TTK retune

Ethan priority: P4 carbine (lore)
Main file: `godot/scripts/tuning.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c120

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. Retune the carbine consts for light arcade recoil and a medium Titanfall-like time to kill using the targets table: scale RECOIL_PATTERN pitch and the view kick consts, set GUN_DAMAGE so a body TTK is about 0.5 s at 720 rpm against 100 health with regeneration, headshot multiplier small (1.5). Update the unit tests for weapon data if they pin the old numbers. Gate and tests pass.

Acceptance: TTK calculation printed in the commit message for body and head shots.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### c126_playtest_move_chain: Playtest route for the movement chain

Ethan priority: P11 playtest bot (lore)
Main file: `godot/tests/routes/movement_chain_route.json`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c121, c122

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. Add a scripted route for the hidden playtest runner (godot/scripts/debug/playtest_runner.gd) that sprints, slides, wall runs, vaults the sm106 cover, mantles the sm107 block and wall climbs the sm109 surface in a hub test lane (create a small test lane only inside the test route if the hub has none), and asserts the speed reached after the chain exceeds the base sprint speed by at least 20 percent. Prints PLAYTEST OK or PLAYTEST FAIL with the numbers. Runs headless or on the private hidden desktop only, never takes the mouse or focus.

Acceptance: Route runs headless and prints PLAYTEST OK.

RULES FOR THIS JOB: follow docs/kb/01-rules.md. Edit only the files named in this job, with the smallest possible change in existing files. The merge gate must pass. Screenshots only from the built EXE on the private hidden desktop, quiet mode, never the Godot editor, no mouse capture, no focus steal. Never use the em dash character. Plain ASCII. Lore text comes only from docs/kb/lore/.

### M5413_move_targets_data: Movement targets data (Titanfall pace)

Ethan priority: P2 movement (lore)
Main file: `godot/scripts/data/movement_targets.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data (extends RefCounted, all const and static): the target table from docs/kb/briefs/lore-movement-gunplay.md section Targets as named consts (BASE_SPRINT_TARGET, CHAIN_MAX_SPEED, CHAIN_WINDOW, CHAIN_STEP, WALL_RUN_MAX_TARGET, CLIMB_SPEED, CLIMB_MAX_TIME, CLIMB_REACH, FALL_SAFE_SPEED, FALL_LETHAL_SPEED, TTK_BODY_TARGET, TTK_HEAD_TARGET, HEADSHOT_MULT_TARGET, PLAYER_HEALTH) and static func as_dictionary() -> Dictionary. Used by tests and by the tuning pass as a reference, never by the game loop.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5414_gunplay_ttk_math: TTK math helper

Ethan priority: P4 carbine (lore)
Main file: `godot/scripts/systems/ttk_math.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure helper (extends RefCounted, all static): static func shots_to_kill(health: float, damage: float, mult: float = 1.0) -> int, static func ttk_seconds(health: float, damage: float, rpm: float, mult: float = 1.0) -> float (time between first and last shot, so (shots - 1) * 60 / rpm), static func damage_for_ttk(health: float, rpm: float, target_s: float, mult: float = 1.0) -> float. Guard divide by zero. Used by the carbine retune and its tests.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5418_perf_target_240: Perf budget target for 240 fps on the 5080

Ethan priority: P10 frame stats (lore)
Main file: `godot/scripts/data/perf_targets.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)

Pure data: consts TARGET_FPS_5080 := 240, FRAME_MS_5080 := 4.17, TARGET_FPS_MIN_SPEC_LOW := 90, FRAME_MS_MIN_SPEC_LOW := 11.1, and static func budget_for(preset: String) -> Dictionary returning the fps and ms per preset (ultra and high for the 5080 at 240 fps, medium about 150, low for the minimum spec at 90). Round 6 canon: 240 fps on the RTX 5080; round 20: 90 fps at minimum spec on low.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.

### M5422_test_movement_targets: Unit test: movement targets and TTK math

Ethan priority: P2 movement (lore)
Main file: `godot/tests/unit/test_movement_targets.gd`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: M5413, M5414

Unit test file read by tests/run_tests.gd: extends RefCounted, every method named test_* takes no arguments and returns a bool. If the target script does not exist (FileAccess.file_exists on the res:// path), print SKIP target missing and return true. 4 to 8 test methods. Target: godot/scripts/data/movement_targets.gd and godot/scripts/systems/ttk_math.gd. Checks: as_dictionary has every const, CHAIN_MAX_SPEED is greater than BASE_SPRINT_TARGET, FALL_SAFE_SPEED is less than FALL_LETHAL_SPEED, shots_to_kill(100, 25) is 4, ttk_seconds(100, 15, 720) is about 0.5 (within 0.05), damage_for_ttk round trips, divide by zero guarded.

RULES FOR THIS JOB: create only the files named in this job. Do NOT edit main.gd, its PARTS list, scripts/tuning.gd, scripts/input_setup.gd, project.godot or any other existing file. Never use the em dash character or the en dash. Plain ASCII. Guard everything so it works headless. Do not open the Godot editor. Headless test runs only. Lore text comes only from docs/kb/lore/.
