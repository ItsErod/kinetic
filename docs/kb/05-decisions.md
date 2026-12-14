# Decision log

Append new entries at the bottom: date, time with zone, who decided, the decision, and why. Never rewrite an entry;
a later entry can replace an earlier one by saying so.

## 2026-12-13

- **Bevy to Godot move** (Ethan). KINETIC moves from Rust + Bevy to Godot 4.8 stable (standard build, no .NET),
  GDScript, Forward+. Bevy is frozen and the Rust crates stay untouched, kept only as reference for tuning and design.
  The Godot project lives in `godot/`. Why: faster iteration toward a playable game.
- **Render mode: PSX with modern lighting** (Ethan). Chunky low-poly models and low-res nearest textures with
  volumetric fog, glow, wet reflections, rain and neon. Rainy neon dusk. Red west, blue east.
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
