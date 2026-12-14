# Rerouted job pt01_playtest_mode

Rerouted from astra because it hit a usage limit (standing rule: limited workers hand their queue to the others). Work on branch godot-duet, same gate, same rules as the rest of your jobs. Claude Code owned some of these files, they are temporarily yours for this job while it is paused.

---

P0 for the automated playtester. Build godot/scripts/debug/playtest_mode.gd (class_name PlaytestMode, added like probe_mode.gd, frees itself unless the command line has --playtest). The gaming PC runs the built EXE with "-- --playtest --quiet --probe-out=<dir>" on a private hidden desktop after every dev build, so it must be fully scripted, mouse free (QuietMode), muted, and quit by itself within 5 minutes (hard limit 300 s).
Behaviour: load the playtest course (job pt02, fall back to the range or hub if it is missing), spawn the real player, and drive it by injecting input actions (Input.action_press or release and Input.parse_input_event for look), NOT by teleporting. Run these segments in order, each with a time limit of 25 s and a success test: run (reach at least 90 percent of the target base speed), slide (enter the slide state, keep momentum), wallrun (enter the wallrun state for at least 0.6 s), vault, mantle, wallclimb, chain (slide into jump into wallrun, speed must not drop under the entry speed), shoot (fire at targets while moving, record shots, hits, recoil kick, ammo use), then a free run lap. A segment whose ability does not exist yet reports ok=false with note "not implemented" (that becomes a bug job automatically, which is wanted).
Stuck detection: if the player has input held but moved less than 0.5 m in 3 s, record {segment, pos, seconds, state} in "stuck" and reroute to the next segment.
Frame stats: record every frame delta for the whole run, compute avg_ms, p95_ms, p99_ms, worst_ms, low1_fps, frames. Budget is 240 fps (4.17 ms average) with 1 percent lows at least 144 fps.
Screenshots: at the start of each segment and at every failure save a PNG (viewport texture get_image) as <probe-out>/<segment>.png, at most 10.
Output <probe-out>/playtest.json exactly like this: {"version": "<build version>", "moves": {"run": {"ok": true, "note": "", "peak_speed": 11.2}, "slide": {...}, "wallrun": {...}, "vault": {...}, "mantle": {...}, "wallclimb": {...}, "chain": {...}, "shoot": {...}}, "stuck": [], "frame": {"avg_ms": 2.1, "p95_ms": 3.0, "p99_ms": 3.5, "worst_ms": 20.0, "low1_fps": 285.0, "frames": 9000}, "errors": ["any push_error text captured"], "shots": ["run.png"]}. Then get_tree().quit(0). The probe report script already reads exactly this file, so keep the keys. Also support "--playtest-segment=<name>" to run only one segment and "--playtest-seed=<n>" for repeatable aim.
Acceptance: gate passes, the code parses headless, a unit test checks the JSON builder and stats math (godot/tests/unit/test_playtest_stats.gd), quiet mode is honoured. Commit message starts with pt01.
Rules for every job: GDScript for Godot 4.8 under godot/ only, one commit starting with the job id, keep the gate passing (headless script check and import), add a unit test under godot/tests/unit when it makes sense, never open the Godot editor or launch the game on the main desktop (headless commands only), automated runs must use QuietMode (no mouse capture, no focus, no warp). Never use the em dash character anywhere. Read docs/kb/05-decisions.md on the kb branch first for Ethan's decisions (Dec 13 and 14, 2026).


MERGED FROM THE LORE BOARD (Dec 14 2026, the lore job c126 is dropped as duplicate of this one): Add the c126 chain speed assertion to the chain segment and also accept a route file godot/tests/routes/movement_chain_route.json if present.

--- c126_playtest_move_chain brief (from docs/kb/briefs/lore-movement-gunplay.md) ---
### c126_playtest_move_chain: Playtest route for the movement chain

Ethan priority: P11 playtest bot (lore)
Main file: `godot/tests/routes/movement_chain_route.json`
Queue priority: 3 (after bugs, pm01 to pm07 and the tablet jobs, before generic refills)
Depends on: c121, c122

Read docs/kb/briefs/lore-movement-gunplay.md (targets table) first. Tonight's answers win: Titanfall pace, momentum chaining. Workers tune values, Ethan playtests, so every number must be a named const that is easy to change. Add a scripted route for the hidden playtest runner (godot/scripts/debug/playtest_runner.gd) that sprints, slides, wall runs, vaults the sm106 cover, mantles the sm107 block and wall climbs the sm109 surface in a hub test lane (create a small test lane only inside the test route if the hub has none), and asserts the speed reached after the chain exceeds the base sprint speed by at least 20 percent. Prints PLAYTEST OK or PLAYTEST FAIL with the numbers. Runs headless or on the private hidden desktop only, never takes the mouse or focus.

Acceptance: Route runs headless and prints PLAYTEST OK.

