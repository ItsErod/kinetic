# Decision log

Append new entries at the bottom: date, time with zone, who decided, the decision, and why. Never rewrite an entry;
a later entry can replace an earlier one by saying so.

## 2026-12-13

- **Bevy to Godot move** (Ethan). KINETIC moves from Rust + Bevy to Godot 4.8 stable (standard build, no .NET),
  GDScript, Forward+. Bevy is frozen and the Rust crates stay untouched, kept only as reference for tuning and design.
  The Godot project lives in `godot/`. Why: faster iteration toward a playable game.
- **Render mode: PSX with modern lighting** (Ethan). Chunky low-poly models and low-res nearest textures with
  volumetric fog, glow and wet reflections. (Superseded: the PSX look was removed Dec 13 and the rain, neon and dusk look was dropped Dec 14, see the Dec 14 7:50 AM entry.) Red west, blue east.
- **First playable scope** (Ethan). The hub, movement and parkour (sprint, slide, wall run, mantle), one carbine with
  range targets, and the wrist tablet screen.
- **Parts architecture** (KINETIC bot). `main.gd` instances part scripts from a PARTS list; parts build nodes in code,
  no .tscn edits except by the integrator, all tuning in `scripts/tuning.gd`. Why: lets many workers code in parallel
  without scene merge conflicts.
- **Third-party assets stay local** (Ethan). git-ignored under `godot/assets/thirdparty/`, packed only into builds,
  because several pack licences ban redistributing raw files and the repo is public.
- **Coding is done on Ethan's machines** (Ethan). The KINETIC bot writes briefs, launches work and reviews.
- **Strata paused** (Ethan, about 9:00 PM ET). Strata had not passed a chunk, so all chunks moved to Claude Code.
- **Claude Code takes all chunks** (Ethan). Claude Code on the PC does c01 to c20, fast-forwards godot-port, and runs
  the review and merge pass over godot-mac, godot-m5 and godot-duet. First playable pushed to godot-port at
  9:01 PM ET (1358e1d).
- **Auto-builder** (Ethan). Every godot-port commit is exported to a Windows EXE on Ethan's desktop, versioned
  v0.2.0-dev.N. First build: v0.2.0-dev.47 at 9:03 PM ET.
- **Strata fixed** (KINETIC bot). Two bugs: the driver read a harmless Godot certificate warning as a crash, and the
  model ran in thinking mode. Both fixed; a test chunk passed in about 4 minutes. Strata restarts on s-prefixed jobs.
- **Live status page** at https://bots.erod.dev (public, Ethan's choice).
- **Knowledge base in docs/kb/** (Ethan). Docs in the repo, readable and writable by Claude Duet and the KINETIC bot.
  Job board grouped by worker; questions as one file each, to avoid merge conflicts.

## 2026-12-13, 9:55 PM ET (queue planning round, KINETIC bot with Ethan's priorities)

- **Ethan's priority order** (Ethan, Dec 13). 1 Animations and full player models (Duet owns the core). 2 Fun movement loop like Mirror's Edge (wallrun, slide hop, mantle and vault first). 3 Range that feels good, scored on fastest time. 4 Carbine that feels like the CoD M4. 5 First match: team deathmatch against bots that parkour. 6 Look: low poly, clean modern lighting, rainy neon dusk, red west and blue east. 7 Gun and movement sounds first. 8 Version tag in a corner, whats new popup, what to test list per build. 9 F9 feedback key. 10 Frame time stats to the bot site. 11 Playtest bot. Every job on the board carries a tag P1 to P11.
- **Player anim state contract** (KINETIC bot, Claude chunk c21 implements it). player.gd gets `func get_anim_state() -> Dictionary` with keys: speed, vel_local (body yaw space, forward is -Z), wish_local, on_floor, crouched, sprinting, sliding, wallrun_side (-1, 0, 1), mantling, mantle_t, vaulting, air_time, look_pitch (radians, up positive), turn_rate, aiming, aim_amount (0 to 1), firing, reloading, inspecting, health_ratio, dead, team. Optional keys later: ledge, ledge_dir, ledge_pull (Duet D33). Bots expose the same function with the same keys. Consumers must treat missing keys as false or zero. Signals, emitted by nodes in group `game_events`: jumped(runner), landed(runner, impact_speed), slide_started(runner), slide_ended(runner), wall_run_started(runner, side), wall_run_ended(runner, meters), mantle_started(runner), mantled(runner), vault_started(runner), died(runner, killer), respawned(runner). Gun adds weapon_fired(shooter), reload_started(shooter), reload_finished(shooter), inspect_started(shooter), shot_hit(shooter, target, headshot). Duet: build D22 and D25 against these names. If you need another key, open a question and Claude adds it.
- **Gun hooks for the viewmodel** (KINETIC bot, chunk c22). gun.gd keeps node `viewmodel`, adds child `WeaponSocket` (grip) and `ProceduralCarbine` (the current mesh), `set_procedural_visible(on)`, `get_muzzle_marker()`, vars aim_amount and inspecting, and a new input action `inspect` on T. Duet D24 attaches arms and the weapon model at WeaponSocket and hides the procedural carbine.
- **Body attach and layers** (KINETIC bot, chunk c23). player.gd gets `attach_body(node, first_person)`, `detach_body()`, `get_body()`, `set_third_person_debug(on)`, child nodes BodyRoot and HeadSocket. Visual layer 19 is the first person body (only the player camera sees it), layer 20 is the third person body (everyone except the player camera sees it). The player camera cull mask excludes layer 20.
- **Third person soldier factory** (KINETIC bot, proposal for Duet D26, answer in questions/ if you disagree). A node in group `soldier_factory` offers `func build_soldier(team: String) -> Node3D`. The returned node has `func set_anim_state(state: Dictionary)` taking the same dictionary as get_anim_state(). bot_agent.gd (Claude c32) uses it when present and shows a capsule placeholder otherwise.
- **Bots live in godot/scripts/bots/, owned by Claude Code** (KINETIC bot). Duet keeps godot/scripts/ai/ (range_bot.gd, bot_nav.gd). Claude's bots use their own waypoint graph (c31) and may read Duet's files only through group and method lookups.
- **Function key map** (KINETIC bot). F1 what to test list, F2 whats new, F3 perf overlay, F4 frame time graph, F5 debug menu, F6 controls overlay, F7 PSX look, F8 movement trail, F9 send feedback, F10 record input, F11 replay input, F12 anim debug viewer (unless Duet documents another free key). Gameplay: T inspect, planned Shift sprint, Q gadget, G grenade.
- **Tester data folders** (KINETIC bot). F9 writes user://feedback/<YYYYMMDD_HHMMSS>/shot.png and state.json. Frame stats write user://perf/<YYYYMMDD_HHMMSS>.json. Recordings go to user://recordings/. On Windows these live under %APPDATA%\Godot\app_userdata\KINETIC\. Pusher scripts (godot/tools/feedback_pusher.ps1, perf_pusher.ps1) read their endpoint and token only from environment variables KINETIC_FEEDBACK_URL, KINETIC_FEEDBACK_TOKEN, KINETIC_PERF_URL and KINETIC_PERF_TOKEN. Never put a URL token or key in a file. The bot site needs matching receive endpoints (the KINETIC bot owns that part).
- **Build info file** (KINETIC bot). The auto builder runs godot/tools/gen_build_info.ps1 before each export to write godot/build_info.json (version, sha, built_at, changes, tests). The file is git-ignored and exported with the build. The version tag, whats new popup and what to test list read it and hide quietly when it is missing.
- **Playtest bot** (KINETIC bot). godot/scripts/debug/playtest_runner.gd (M5053) runs only with the user arg --playtest, drives the real player with Input.action_press from a JSON route (godot/tests/routes/hub_route.json, written by Claude in c41) or replays a recording made with F10 through the Strata input recorder. It prints PLAYTEST OK or PLAYTEST FAIL. The gate runs it as a stage (c41).
- **Skipped duplicates** (KINETIC bot). G025 (damage numbers, same as M5004) and G027 (screen shake, same as M5010) are skipped. G017 (rain splash, same as M5025) and G018 (neon flicker, same as M5016 and D16) were already finished by M1 before the skip was loaded; review keeps whichever merged first and drops the other. M5008 (tracers and decals) overlaps Claude chunk c17.
- **Helpers that Duet may use** (KINETIC bot). M5 writes optional pure helpers: systems/two_bone_ik.gd, spring_damper.gd, locomotion_blend.gd, footstep_phase.gd. Use them with a ResourceLoader.exists check, or write your own. Do not wait for them.
- **Queues loaded** (KINETIC bot, 9:50 PM ET). Claude c21 to c42, Gaming PC s13 to s29, M1 G032 to G045, M5 M5026 to M5055, Duet D21 to D36. The job board and docs/kb/briefs/ hold the details.

## 2026-12-13, 10:00 PM ET (loadout slots, Ethan)

- **Loadout slots: four** (Ethan, 2026-12-13 10:00 PM ET). The loadout has four slots: primary, sidearm, blade, tactical, in that order. The blade is its own slot, not just quick melee. This supersedes the provisional primary, secondary, tactical default (9:58 PM ET answer in questions/20261213-2131-duet-loadout-slots.md), the 3-slot list (primary, sidearm, blade) in 04-design-specs.md and the D12 tablet brief. The tablet loadout page (godot/scripts/tablet/page_loadout.gd) and profile_store use these four slots in this order.

## 2026-12-13, 10:30 PM ET (wrist tablet as the game shell, Ethan top 2 priority with visuals)

- **Tablet is the main menu and info hub** (Ethan). The game boots straight into a first person ready room with the left arm raised and the wrist tablet showing the main menu. Play goes to the hub (the social space). Every piece of information lives in tablet menus and submenus. Tab raises the same tablet in the hub and in matches. Camera dips slightly, tablet fills about 75 to 80 percent of the screen, background blurs a little. Full spec and jobs: briefs/tablet.md. Old Bevy tablet tasks T100 to T112 are obsolete.
- **Defaults chosen by the KINETIC bot, change on request** : no 2D title screen; ready room camera pitched about 35 degrees down; tablet screen is a 1280 x 800 SubViewport driven by a camera ray onto the screen quad (mouse), plus keyboard and gamepad; main menu entries Play, Loadout, Customize, Profile, Leaderboards, Settings, Quit; in game tabs MAP, OBJECTIVES, SCOREBOARD, LOADOUT, SETTINGS, MESSAGES, LOGS; game never pauses and the tablet slows movement to 50 percent and blocks shooting; Esc opens the tablet main menu with RESUME and LEAVE MATCH; the tablet mesh is a placeholder primitive with a swap point for the Blender model at res://assets/models/tablet/tablet.glb.
- **Skip flags** (KINETIC bot). The hub is built at once, as before, with the user arg --hub, in headless mode, or with env KINETIC_SKIP_MENU, so the smoke test, playtest bot and hidden build checks keep working.
- **Tablet page contract** (KINETIC bot). Pages are Control scripts godot/scripts/tablet/page_<id>.gd at 1280 x 800 with page_title, refresh(), handle_action(action) and optional signals navigate, back_requested, action_requested. Settings are stored in user://settings.cfg section tablet_settings. Details in briefs/tablet.md.
- **Arm contract with Duet** (KINETIC bot, Duet job D37). Group tablet_arm, set_raise(t), get_wrist_socket(), set_sway(strength), signals raise_finished and lower_finished. Claude's tablet_rig uses it and falls back to a placeholder forearm.
- **Ownership** (KINETIC bot). Claude Code owns tablet_ui.gd, tablet_device.gd, tablet_rig.gd, tablet_math.gd, game_flow.gd, ready_room.gd, wrist_tablet.gd, hud.gd and visor_hud.gd. Pages are owned by the worker that created them. Duet keeps page_loadout, page_stats, page_map and tablet_arm.
- **HUD** (Ethan, vision doc). A cool Fallout 4 power armor or Iron Man style helmet visor with colours the player customizes on the tablet (settings_hud page). PSX look removal (Ethan, about 10:20 PM) means there is no PSX setting on the tablet.

- **PSX and low poly view removed entirely** (Ethan, Dec 13 2026, about 10:20 PM: "get rid of the poly view, I don't like it"). Removed, not just disabled: the PSX post process (psx_post.gd and its shader), the F7 psx_toggle action, any render style option or KINETIC_RENDER_STYLE=psx, the low resolution offscreen upscale (scaling_3d_scale 0.5), nearest filtering, dither, vertex snap shaders, the PSX props and the PSX tests in the gate. Job c90 does it and adds a gate check that keeps it gone. This replaces the "Render mode: PSX with modern lighting" and "P6 low poly" entries above and answers the open question in 00-vision.md about keeping F7: removed.
- **Visuals are P0** (Ethan, 10:16 PM). Every queue runs the visuals overhaul first; the plan is docs/kb/briefs/visuals-overhaul.md. Wrist tablet jobs alternate with it.
- **Visual parts keep their own consts** (KINETIC bot). Files in godot/scripts/visual/ and the new hub pieces keep tuning constants in a block at the top of the same file instead of tuning.gd (contested file). Owner of each file is the worker that created it. world_look.gd is the single owner of the WorldEnvironment, sun and camera attributes (Claude, c92). MaterialLib (scripts/visual/material_lib.gd) is the only way to get a surface material; it falls back to procedural PBR when the git-ignored texture sets are missing.
- **Visual layers** (KINETIC bot). Layer 18 is the viewmodel pass (own fov), 19 first person body, 20 third person body. Decals, reflection probes and lights exclude 19 and 20.
- **Concept art direction locked** (Ethan, Dec 13 2026, 10:31 PM ET). Ethan approved the arena, soldier, tablet menu and weapon concepts as the art direction. They are the LOCKED TARGET in [concept/](concept/README.md); new concepts there stay candidate until Ethan picks.

## 2026-12-13, 11 PM ET (efficiency and coordination pass, KINETIC bot, Ethan: "get things running more efficiently")

- **Strata (PC) hang fixed.** Cause: the llama server restarted while codex was mid job, and codex waited on a dead connection for 40 minutes. driver.ps1 now runs codex with a 15 minute hard timeout (override: kinetic-refs/codex-timeout-min.txt), kills the process tree on timeout, retries once, then skips the job (.fail) instead of exiting the driver. Prompts go in through a file, not the command line.
- **M5 failures fixed.** Tests under godot/tests are allowed paths (was a bad path error). LLM timeout 2400 s to 900 s. Retries now include the previous rejected code plus the exact errors, 3 attempts, and a pitfalls.txt that teaches the model from past parse errors. Failed jobs are reopened every loop with a shorter re-brief, not only when the queue is empty.
- **Refill thresholds.** kinetic-refill.py on M1 and M5 refills at fewer than 14 open jobs (was 5) so each machine keeps hours of work queued. M5 had 37 open jobs, M1 9 (tablet and visuals first).
- **No duplicates.** All 45 open M1 and M5 jobs checked: no two target the same file, and none exists yet on godot-port, mac, m5, duet or strata. The known overlaps listed above (G017, G018, G025, G027) were already dropped.
- **Ownership and overlap.** Area owners table added to 02-architecture.md. M1 and M5 RULES.md now say: skip areas you do not own, create only new uniquely named files. New scheduled task "KINETIC Overlap Check" runs pipeline/overlap-check.py every 10 minutes (read only) and writes overlap.txt, overlap.json and overlap.log. First run: 0 overlapping files.
- **Mouse stuck in the corner (Ethan: mouse sticks top left of the second monitor).** Probable cause: the game captured or clipped the cursor during automated launches, and a private desktop does not stop ClipCursor (it is window station wide). Actions: (1) the KINETIC Build Probe task is disabled; (2) new top Claude job c88_quiet_mode (godot/scripts/debug/quiet_mode.gd, all mouse mode writes go through QuietMode.set_mouse_mode, never captured or confined, no warp, no focus, no always on top in --probe, --quiet, --write-movie or headless runs, plus a gate rule that forbids raw mouse mode writes); (3) hidden-desktop.ps1 now has a cursor guard that releases a clip rect near 0,0 sized like a probe window and counts hits; (4) build-probe.ps1 passes --quiet, only probes builds that contain quiet_mode.gd, and disarms itself (probe-disabled.flag) if the guard ever fires; (5) all gate and test launchers use --headless, only the probe launches the EXE and only through the private desktop. Re-enable the probe task only after c88 is merged and a build containing quiet_mode.gd exists.

- **Realism bar raised** (Ethan, Dec 13 2026, about 10:41 PM ET: "I want them to look less like AI"). The 4 approved concepts now count for mood and colour only. New concepts and all models and textures aim for grounded photographic realism; see [concept/](concept/README.md).
- **20 realism pass concepts locked** (Ethan, Dec 13 2026, about 10:50 PM ET: "those are perfect", "all of them"). All 20 grounded concepts in [concept/](concept/README.md) are LOCKED targets next to the original 4. Five HUD options added as candidates for Ethan to pick.
- **HUD direction** (Ethan, Dec 13 2026, about 10:55 PM ET, picked HUD 1 and HUD 4). Diegetic first: ammo counter on the gun, health and minimap on the forearm tablet. Plus thin Titanfall style angular panels on screen for movement speed, the wallrun meter and the compass only. HUD 2, 3 and 5 are retired. Target image: [concept/hud_final.jpg](concept/hud_final.jpg). This replaces the earlier visor HUD direction (Fallout 4 and Iron Man style) for the in game HUD.
- **HUD movement panel placement** (Ethan, Dec 13 2026, about 10:58 PM ET: the panel was blocking the tablet map). The speed and wallrun meter panel lives in the lower right of the screen and must never overlap the forearm tablet. hud_final.jpg updated to match.
- **v3 concepts locked** (Ethan, Dec 13 2026, about 11:03 PM ET: "i like those concepts"). All 9 v3 concepts (player turnaround, forearm tablet mount, tablet loadout and customize, visor HUD, lighting moodboard, 3 alternates) are LOCKED in [concept/](concept/README.md). Alternates stay approved art, not the build direction. [modeling-reference.md](modeling-reference.md) collects the references, budgets and team mask convention for model makers.

## 2026-12-13, 11:30 PM to 11:40 PM ET (worker lanes, limits, merging; KINETIC bot, Ethan's card answers)

- **Limit handoff is a standing rule** (Ethan: "when a cloud agent hits a limit then move jobs to other agents"). Detection on the first limit or not-ready message, flag file with reset time, reroute script, automatic resume. Live test: Claude hit its 5-hour limit at 11:17 PM ET and its queue moved to Astra and Duet by 11:19 PM ET (reset at 1:32 AM ET).
- **Astra added as a permanent worker** (Codex with GPT 6.3 Astra, branch godot-astra, hidden driver, own queue, refill and status row). Ethan: Astra does everything Claude used to do while Claude is limited and stays a full peer after.
- **Merging replaced.** Any worker may merge into godot-port after the gate passes (merge lane, see 01-rules). Gate is parse plus import only; unit tests run after the merge; failures become jobs for Astra. Auto Build builds after every merge. GitHub releases at milestones only. v0.2.0 is tagged when the tablet menu works end to end (not before).
- **Handout and failures.** Own queues, idle workers steal from the longest queue within allowed paths. Failing twice moves a job to a stronger worker (M1, M5, Astra or Strata, Duet), skipping paused, limited or wrong type workers. Local model jobs may run up to an hour.
- **Machines.** M1 maximum load 24/7. M5 pauses while Ethan uses it. PC pauses heavy work when any fullscreen app is in front. Claude after its reset takes the hardest jobs only. Duet is kept nonstop.
- **Strata is models only** (Ethan, 11:15 PM). Non-model briefs moved to Astra, M1, M5 and Duet. 36 model briefs queued (sm001 to sm048: weapons, hub props, arena block kit).
- **Priorities.** Bugs from builds first, then player model and first person arms, then the wrist tablet menu. Queues refill automatically from the kb briefs and job board. Workers may refactor old code when the gate still passes. Plenty of tests.
- **Audit fixes applied.** M5 HTTP 400 root cause: the LM Studio model was loaded with 4 parallel slots, so each request only got a quarter of the 16384 token context, and any larger prompt failed. Fixed with --parallel 1, a prompt size guard on max_tokens, and the load check reloads a model that was loaded with the wrong parallel setting. M1 got the same Godot parse check and pitfalls list as M5, a path check that marks wrong path jobs as moved instead of failing, and a refill that only proposes godot/scripts/*.gd jobs with duplicate titles removed. M1 test jobs (G211 to G216, G218) moved to M5. Test and small script jobs moved from Astra to M5 (with the target script source embedded in the prompt). Escalation classifies errors: path errors go to a worker allowed on that path, infrastructure errors are retried in place.


## Round 5 and 6 decisions (Ethan, Dec 13 and 14, 2026, answered with cards) and the automated playtester
- **Movement feel** (Ethan, round 5): base run at Titanfall pace (faster than Mirror's Edge); chain moves for speed (momentum carries between slide, jump, wall run, vault and mantle); moves in scope are wall run, slide, vault and mantle, wall climb; shooting is allowed during most moves but not while hanging or pulling up a climb; light arcade recoil; medium Titanfall-ish time to kill; fall damage only on huge drops; workers tune the numbers (movement_tuning.gd, gun_tuning.gd, combat_tuning.gd) and Ethan playtests. Jobs tune01 to tune06 in Astra's queue.
- **Look and maps** (Ethan, round 6): team color lights the players AND each team's side of the map (red west, blue east, neutral white in the middle atrium); first map is an overcast daytime, large (6v6), mostly indoor facility with corridors, battle-worn with scorch marks and damage; priority effects are volumetric fog, reflections and bloom on lights; target is 240 fps on the RTX 5080; HUD is minimal and mostly diegetic on the wrist and weapon. Jobs map01 to map03, fx01 to fx04, hud01 (Astra queue, Duet takes the tail through the feeder) and Strata kit models sm050 to sm057 (scorched panel, pipe bundle, vent grate, cargo crate, ceiling light strip, skylight frame, damaged door frame, floor grate).
- **Automated playtester** (Ethan, Dec 13, 2026, "make the gaming PC a playtester as well"). After every dev build the probe task runs Phase C: the built EXE with "-- --playtest --quiet --probe-out=<dir>" on the private hidden desktop only (muted, no mouse capture, no focus, never the Godot editor). The game side is godot/scripts/debug/playtest_mode.gd (job pt01), a scripted bot that injects input over the course from job pt02 and exercises run, slide, wall run, vault, mantle, wall climb, a chain and shooting, then writes playtest.json (moves with ok and note and peak speed, stuck states, frame stats, errors, screenshots). pipeline/build-probe.ps1 skips Phase C while gaming.flag or blender.flag exists (fullscreen app, heavy game, Blender), needs 12 GB free RAM to start, and stops the run first if free RAM falls under 9 GB, so about 10 GB stays free for Firefox and Windows and the Strata RAM guard is never the one to pay. pipeline/probe-report.py turns the result into the report on the builds page (extra playtest screenshots included) and queues one bug job per failure (bug_pt_<build>_<area>, front of Astra's queue, at most 5 per build).
- **Perf budget checks** (Ethan, 240 fps target). The playtest report checks average frame time at most 4.17 ms (240 fps) and 1 percent lows at least 144 fps and files a bug job when the budget is missed. Per system slice (godot/README.md, job pt03): total 4.17 ms, fog 0.5, reflections 0.6, bloom 0.2, lights 0.8, scripts 0.7, rest 1.3. Job fx04 does the optimization pass. Note that the hidden desktop run measures the engine render path at 1280 x 720, so treat it as a regression guard and the true 240 fps at 1440p check as Ethan's morning playtest.
- **Watchdog** (Ethan, Dec 14, 2026 12:05 AM). The KINETIC Watchdog scheduled task restarts dead worker tasks and drivers whose job ran far too long, clears stale flags and keeps non-model briefs out of Strata's queue. It never alerts anyone; every fix is one line in hub-logs/godot/watchdog.log. Pause it by creating watchdog.pause in that folder.
- **Probe fix jobs now go to Astra** (not Claude), because Claude is often at its limit.

## 2026-12-14, about 12:30 AM ET (card answers applied across the game, KINETIC helper, authorized by Ethan: "Remember the old question card we did, use those answers for a ton of stuff", and he left the KINETIC bot in charge until morning)

- **Story moves from draft to canon where tagged.** 00-vision.md section 11 called the story open. Items tagged (canon) in lore/story-bible.md are now locked and every worker uses them: world, NFR, Blackwater Ridge, Project KINETIC, Task Force Halcyon, ARGUS, Kestrel and Bastion with Renner and Crane, the Remnant (white, goal wipe out the corps, faceless leader), Sato (neutral arms dealer, heavily cybernetic, half rebuilt, secret Halcyon survivor), the sealing of the base to hide the cloning program, seasons S0 to S3 and their endings, Kestrel and Bastion teaming up uneasily in Season 3, story year 2087. Proposed detail stays changeable and lives in data files. All answers are in lore/card-answers.md.
- **Tonight's newer answers win** (rounds 5 and 6, Dec 14). Titanfall pace replaces Mirror's Edge pace. Momentum chaining replaces "no momentum rewards". Wall climb is added to the v0.2.0 move set; grapple and double jump stay gadget only, so the Rooftop Yard grapple save is dropped for now. The first map is a large indoor overcast battle-worn facility for 6v6, lit by team on each side; the Rooftop Yard stays canon but moves behind it (held for Ethan's confirmation). Rainy neon dusk stays as a lighting variant. Target 240 fps on the 5080. HUD minimal and mostly diegetic. Full list and what is still unclear: lore/conflicts-and-open-questions.md (C1 to C15).
- **Jobs added** (appended to the end of 03-job-board.md, briefs in briefs/lore-*.md): 95 jobs, queue priority 3, behind bugs, pm01 to pm07 and the tablet. Strata gets models, textures and decals only (sm101 and up). Held: c133 and M5416 (Rooftop Yard).
- **Spoiler guard.** Season 0 text never reveals S1 or later secrets (reveal schedule in the story bible section 8). A unit test (M5421) scans the lore data files for the Remnant, the Uplink, Sato's secret and the Halcyon training reveal, and for em dashes.


## Overnight idle fix, Mac refills and Strata base (KINETIC bot, Dec 14 2026, 7:35 AM ET)
- **M5 refill crash** (Ethan: no downtime). The M5 refill prompt (about 6300 tokens, max_tokens 4000) crashed the LM Studio MLX backend 47+ times, so M5 sat idle from 06:07. LM Studio context is 16384 with parallel 1, which is fine. Fix: the refill (worker.py and kinetic-refill.py) now promotes ready made job files from ~/kinetic-ready/m5 first (no model call), and only then asks the model with a short prompt (folders and script names only, 5 jobs, max_tokens 1500).
- **M1 refill** adds 0 jobs: same ready folder first (~/kinetic-ready/m1), a shorter prompt, and the log now says why items were rejected. M1 also got a Godot 4.8 syntax cheat sheet appended to its RULES.md and M5's pitfalls list.
- **Hand queued work**: M5 78 jobs (21 movement, perf and playtest logic scripts, 57 unit tests for untested scripts), M1 39 small scripts (minimal diegetic HUD widgets, fx, world, audio), plus 90 reserve test jobs for M5 and 30 reserve scripts for M1 in the ready folders.
- **Strata base**: godot-strata now contains origin/godot-port (merge commit d97f092, the only conflict was godot/scripts/hub/stencil_decal.gd.uid, resolved with the godot-port version, no force push). Codex timeout for Strata model jobs raised from 15 to 35 minutes (refs/codex-timeout-min.txt).
- **Releases**: (Superseded Dec 14 2026, 8:04 AM ET: tags v0.1.0 and v0.2.0-preview.1 are published as GitHub releases. Every version is tagged and released with Windows and Mac zips; see the 10:25 AM entry below.)

## 2026-12-14, 7:55 AM ET (photoreal 4K look, no neon, grim hazy art direction, KINETIC bot; authorized by Ethan: "I meant moreso the 4k realistic graphics", "Drop the whole neon stuff", "Just make it a grim place like blade runner")

- **Art direction (locked):** grim, hazy, brutalist military facility in the daytime under an overcast sky, the Blade Runner 2049 mood without the neon: dusty air, heavy concrete, stained and corroded steel, muted desaturated greys, browns and dull amber, thick grey or amber volumetric fog with depth falloff. The red and blue team lighting is the main saturated color (plus small team colored armor accents on soldiers, Ethan, Dec 14 2026, 12:59 PM ET). Fog is for mood, never for darkness.
- **Hard rule: no neon.** No neon skyline or glowing window towers, no magenta, cyan or purple world light, no floating neon signs or holo panels, no purple or night sky, no rain particles. Practical industrial lights only. Rule 10 in 01-rules.md. The wrist tablet keeps thin cyan UI lines as a screen (pending Ethan if he wants it neutral). (Superseded by the 7:49 AM entry below: the tablet UI is tinted to the team color.)
- **Overrides:** the rainy neon dusk, golden hour and purple synthwave grade in VISUAL_AND_RENDER_SPEC.md, visuals-overhaul.md, 00-vision.md and the c92 to c99 briefs are superseded. The rainy_neon_dusk preset variant (c127) is deleted, not kept.
- **Render spec:** [specs/render-photoreal-4k.md](specs/render-photoreal-4k.md). Forward+, SDFGI (not VoxelGI or LightmapGI), AgX tonemap with exposure 1.6, readable floor and weapon floors, procedural 32 cube grading LUT, wide soft bloom, no chromatic aberration, light sway only, DoF only when aiming. Two presets: Max Quality 4K (native or FSR 2 Quality, 60 to 120 fps) and Competitive (2560x1440, 240 fps average, 1 percent lows 144 or more).
- **Why now:** Ethan on dev.545: "I feel like I can barely see anything". Quick jobs M5801, G801 to G804 and M5802 go to the front of the Mac queues for the first dev build after dev.546.
- **Textures and models:** hero sets at 4096, tiling sets at 2048, detail normals, RGB mask maps, 512 px/m world and 1024 px/m hero density; weapon and hero prop budgets raised (modeling-reference.md). Strata makes the models, textures and decals only.
- **Playtester:** per preset perf checks and a LOOK_AUDIT (luminance and no-neon census) are specified in section 14 of the spec; the Phase C harness change (run both presets and parse LOOK_AUDIT) is a follow-up on the PC pipeline scripts.
- **Held back for Ethan:** whether the tablet UI cyan should go neutral, and whether the Rooftop Yard keeps any skyline at all.

## Dec 14, 7:49 AM ET: tablet UI color and Rooftop Yard skyline (Ethan, cards)

- Wrist tablet UI: tint to the local player's team color (red or blue) instead of thin cyan. Readable, no neon glow or bloom. Jobs G820, M5821, Duet D57.
- Rooftop Yard: huge brutalist megastructures fading into the grey fog as the skyline, no lights or signage. Jobs M5822, G821, Duet D58.
- Both written into specs/render-photoreal-4k.md section 0.1 and briefs/tablet.md.


## Dec 14 RAM and Strata stall findings
- Strata engine alone holds about 28 GB working set and 44 GB private (page locked expert cache plus arena) on this 64 GB PC. It was not other apps.
- Strata kept dying from two causes: (1) the RAM guard stopped it when free RAM dipped under 10 GB about 12 minutes after each start, (2) the player model (pm01) Blender runs, 3 seconds each every 2 to 3 minutes, each stopped Strata and Ollama and relaunched them afterwards.
- Fixes: dynamic floor, optional heavy work paused first, restore debounce of 5 minutes, memory sampler.
- Astra (gpt-6-astra) had been out of workspace credits since about 04:37 and the driver logged it as "codex timeout". Fixed detection, queue handed to Duet.


## 2026-12-14, 10:14 AM ET: round 8, the big blockers (Ethan, cards)

- **Map 01** is a Barracks and Assembly wing. The Rooftop Yard becomes map 02. (Replaces "Rooftop Yard first PvP map" and the held map order.)
- **Hub build target:** the concept hub rooms (common hangar, lounge, armory, briefing room, shooting range). The arcade hub pieces (jump pads, updraft fans, crumble platforms, boost rings, data shards) are not the target.
- **v0.2.0 tag gate:** the wrist tablet, nanobot live assembly and the gunsmith all working end to end. Replaces "tablet only" (Dec 13, 11:30 PM).
- **Pace stays:** Titanfall pace, sprint 10.8 m/s, chain soft cap 17 m/s. "Mirror's Edge pace" is gone from 00-vision.
- **v0.2.0 weapons:** carbine (M4 STANAG curved 30-round mag), sidearm (RMR-style red dot at the rear of the slide, low co-witness front sight), combat knife, plus the SMG. No grenade in v0.2.0.
- **Team colors: still undecided.** The next build shows #E3262E / #2E7DFF (specs) side by side with #ff2a3a / #2a7bff (code) and Ethan picks. Both are noted as pending, neither is canon.
- **Polygon budgets:** the 4K numbers win: soldier 30k to 40k tris, first person arms plus weapon 60k. The lighter numbers (soldier 8k to 20k, arms plus carbine 20k, under 350 tris) are removed.
- **First bot match:** 6v6 team deathmatch on map 01, the player plus 11 bots.

## 2026-12-14, 10:16 AM ET: round 9, look, releases and movement (Ethan, cards)

- **Wear:** medium battle-worn on top of the clean look: scorch, chipped paint, debris near breaches.
- **Release cadence:** one v0.2.0-preview GitHub release a week, with Windows and Mac zips, until v0.2.0.
- **Gauntlet:** the v0.1.0 gauntlet comes back in Godot as the solo mode (PB ghost, splits, +2 s per miss).
- **Ledge hang** is in v0.2.0 with one-handed shooting. Shooting while vaulting is allowed.
- **Grapple** returns as the first gadget in v0.2.x.
- **Path guidance:** subtle dull amber edge paint on climbable surfaces (never red or blue, never emissive).
- **Nanobot assembly look:** a particle swarm that converges and hardens. Replaces the wireframe fill spec. No neon: grey nanites, the team color tint is the main saturated color (plus small team colored armor accents on soldiers, Ethan, Dec 14 2026, 12:59 PM ET).
- **Gunsmith v0.2.0 depth:** optics, muzzle and magazine.

## 2026-12-14, 10:18 AM ET: round 10, assets, bots, audio and story (Ethan, cards)

- **Third-party assets:** CC0 only, still never committed to the repo.
- **v0.2.0 animation scope:** first person arms and body plus third person locomotion for bots.
- **First match bot difficulty:** medium, roughly Titanfall grunts.
- **Leaderboard v0.2.0:** mock only until Steam login. api.kinetic.erod.dev stays a mock.
- **Sound:** CC0 libraries (Freesound CC0, Sonniss GDC packs) with a credits file. Short spec started: specs/audio.md.
- **ARGUS voice:** local TTS, cold and clinical.
- **v0.2.0 story features:** tablet logs and codex.
- **Season 0 launch maps:** map 01 (Barracks and Assembly wing), the Rooftop Yard and the Kill House.

## 2026-12-14, 10:18 AM ET: process (KINETIC lead)

- **KB ownership:** each bot owns its kb sections. KINETIC Pipeline: rules, machines and checks. KINETIC Art: specs, concepts and modeling. KINETIC lead: vision, design, decisions, story and releases. Anyone else sends changes to the owner (01-rules.md and README.md).
- **Strata:** models first, then any sr_* job when idle. Replaces "Strata is models only" (Dec 13, 11:15 PM) and "Strata is NEVER a destination".

## 2026-12-14, 10:21 AM ET: story canon (Ethan, cards)

- **Sato:** Kenji Sato, 58. His left side is rebuilt with cybernetics. Quiet and dry. Still the hidden Halcyon survivor and a cybernetic arms dealer.
- **Remnant leader:** Commander Aric Vale, the original Task Force Halcyon commanding officer, kept alive by nanites. White and faceless, Season 3.
- **The 2064 Halcyon Incident:** a nanite breach in the Project KINETIC foundry dissolved everyone without an implant.
- **Dax Renner:** saw his own copy during the breach and burned the foundry floor to escape; that is where his scars come from. This implies Renner was cloned and has Halcyon ties: hinted, never stated, matching the players-are-copies rule.
- Written into lore/story-bible.md, lore/conflicts-and-open-questions.md (C16 to C19) and briefs/lore-characters-factions.md; the matching open questions are closed.

## 2026-12-14, about 10:25 AM ET: stale kb items fixed (KINETIC bot, all already decided)

- **Releases:** the 7:35 AM "no tags and no releases" note is superseded. Tags v0.1.0 and v0.2.0-preview.1 were published at 8:04 AM. Every version is tagged on GitHub with Windows zips, and Mac zips too.
- **RAM floor wording:** about 3.5 GB free while Ethan is away and 10 GB while he is present on the RTX 5080 PC (not always 10 GB), in 01-rules Machines and the movement brief.
- **01-rules additions:** never send external messages or emails without Ethan's approval; ask open questions (in cards) before proposing options; everything on the PC runs hidden at background priority with no focus steal or mouse grab, and the Godot editor is never opened (quiet EXE and headless only); a worker that hits a usage limit hands its jobs to other workers right away. "Do not use class_name" is removed (live code and checks use it).
- **Escalation:** the three chains (01-rules M1, M5, Astra, Duet; escalation/README M1, M5, Strata, Claude; limit handoff Astra, Duet, Claude) are collapsed into one, the newest: M1, then M5, then Astra (or Strata for model jobs), then Duet. Limit handoffs use the same order. kinetic-escalate.py still needs the matching change (Pipeline).
- **Art direction everywhere:** no neon, grim hazy Blade Runner 2049 overcast, red and blue team light as the main saturated color (plus small team colored armor accents on soldiers, Ethan, Dec 14 2026, 12:59 PM ET), tablet UI tinted to the team color (not cyan): 00-vision, 04-design-specs, concept/README, modeling-reference, story bible and map briefs.
- **Animation cadence:** step cadence scales with ground speed, capped at 1.6x (specs/kimodo-anim-clips.md, k01 brief).

## 2026-12-14, about 10:30 AM ET: lead decisions and doc cleanup (KINETIC lead, asked by Ethan)

- **Camps swapped:** the Kestrel camp (seized NFR motor pool) is on the west road and the Bastion camp (walled compound around the old gatehouse) is on the east slope, so red sits west and blue east, matching the map lighting. Updated in the story bible, lore-maps, loading and hub text, and the tablet logs.
- **Brightness target unified:** the median of per-shot mean luminance sits between 0.30 and 0.40 everywhere (render spec readability floor and look audit, the look pass, checks.md C22 notes). The gate fail limits stay as the safety floor and ceiling. The BRIGHT dict in kinetic_gates.py still needs the matching target (Pipeline).
- **Performance:** "uncapped" is gone from 00-vision; the target is 240 fps on the 5080 (Competitive preset, round 6) plus a 60 to 120 fps Max Quality 4K preset.
- **Docs:** 00-vision section 15 now describes the current workers, merge lane and bots; duet-handoff.md is rewritten for the merge lane and the grim overcast look; visuals-overhaul.md is history only with pointers to 04-design-specs and the render spec; README branch table refreshed from git ls-remote.
- **Concept images:** alt_C_neon_night.jpg and the retired holo HUD 5 (hud_5_hybrid_holo.jpg) moved to concept/superseded/ with a note.

## Round 11 (Ethan, Dec 14 2026, 12:57 PM and 12:59 PM, relayed by the lead)

- **Hub demo this week.** Interior rooms plus an open yard under an overcast day; four small rich rooms (shooting range, armory with guns on display, team locker with customization, briefing room); lived in with idle soldiers, bots on the parkour course, technicians and drones, and ambient sound. References: Blade Runner 2049, CoD Modern Warfare 2019, Battlefield 2042, The Division. Brief: briefs/i08_hub_demo.md. i07 Rooftop Yard is deferred.
- **First arsenal:** carbine, pistol, SMG and knife only. Shotgun and marksman art jobs dropped. Gun feel: weighty like Battlefield, light arcade recoil, full ADS, only a few sights and skins.
- **Soldiers:** light tactical runners built for parkour, not heavy armor (slim plate carrier, soft gear, light helmet or cap, gloves). Spec: briefs/player-model.md (Character answers), briefs/i05_soldier_on_bots.md.
- **Team identification:** red or blue team lighting plus small team coloured armor accents. This replaces 'red and blue team light are the only saturated color'; nothing else may be saturated. The neon gate is unchanged (it already allows team red and blue).
- **Always first person** with the full body and legs visible when looking down; the first person body is the real soldier mesh with the head hidden.
- **Animation feel:** grounded and physical like Mirror's Edge, at high speed. Key moves: wall run, slide, vault, mantle, ziplines, wall climb. NO double jump (removed from the gadget pool too). Movement pace stays at the Titanfall pace of round 5; only the animation and camera feel follow Mirror's Edge. See specs/kimodo-anim-clips.md.

## 2026-12-14, 1:33 PM ET: hub navigation, Effekseer, skipped libraries (KINETIC lead)
- **Hub navigation:** soldiers, technicians and drones move on a baked NavigationRegion3D with NavigationAgent3D and avoidance; no hand scripted waypoint paths for them; scripted parkour runners keep their paths. Drones: avoidance only at a fixed height. Spec: briefs/i08_hub_demo.md section 3.4.
- **Effekseer:** a post demo check only (i00d): does the MIT Effekseer Godot 4 plugin work on Godot 4.8 for Windows and macOS exports; evaluate against GPUParticles3D only if it does. No plugin files in the repo before approval.
- **Skipped:** Godot Voxel (destructible terrain, needs a custom engine build) and ozz-animation (duplicates AnimationTree).

## 2026-12-14, 1:59 PM ET: hub look v2 (Ethan, via the KINETIC lead; written 2:20 PM ET by KINETIC Art)
- **Direction:** the hub should look "kinda like both of these" (two reference sets, kept out of the repo, never used as AI generator input). Yard: flat grey overcast with no hard sun, cool grey volumetric fog that hides everything past about 100 to 150 m, a desaturated cool grade, soaking wet concrete and asphalt with mirror puddles (SSR) against matte walls, a few hot warm practicals (floodlamps, burning barrels, at most one flare) with strong bloom, dense clutter, DOF on ADS and no motion blur. Interiors (armory, team locker, briefing): low key, red or blue TEAM emissives (big screens, LED trim, signage) as the main light, polished floors and metal, strong bloom, tight dense rooms; military, not a cyberpunk city. Bridge: team signs by the doors out to the yard, reflecting on the wet ground.
- **Colour rule update:** saturated colour stays limited to team red and team blue (team light, team emissives, small soldier accents), with one new exception: hot warm practicals in the yard only. Magenta, green, cyan and purple emissives, ad signs and cyberpunk props still fail. This extends the Round 11 team identification entry; it does not replace the no-neon rule.
- **Brightness target:** the single median luma band (0.30 to 0.40, 10:30 AM entry) becomes per zone: yard 0.30 to 0.40 (unchanged), interiors 0.12 to 0.25 with a highlight and team-light check, range 0.18 to 0.30, door shots 0.18 to 0.35. kinetic_gates.py BRIGHT and LOOK_AUDIT need the zone field (Pipeline, step i02m).
- **Tonemap:** AgX stays (no Filmic); yard exposure 1.3, interior 1.0, camera auto exposure off in the hub.
- **Spec and steps:** specs/hub-look-v2.md; steps i02g to i02m (i02 brief), i01j and i01k (i01 brief), i08r to i08w (i08 section 5), queue in i00 "Look v2 queue". Judge doc specs/hub-judge-angles.md revised (hard fail 1 and 4, rubric R8 to R10, new stills, locker camera position check). CHEAP items (fog, wet roughness, SSR, bloom, emissive trim) go into tonight's hubdemo1 cut; the rest into the lighting and armory gauntlet passes.
- **Superseded:** i01f (wet patches via the unshaded wet_surface_material.gd), the dull amber interior work lamps, the white yard floodlights, the extinguished fire barrel, and the neutral grey briefing screen UI (it becomes the big team screen).
