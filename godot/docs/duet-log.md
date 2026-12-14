# Duet worker log

One line per job: job, status, wiring.

- D01 team_manager.gd: done, gated on linux (import, test_team_manager, smoke). Wiring: autoload named TeamManager or child of main; joins group "team_manager".
- D02 spawn_system.gd: done, gated on linux (import, test_spawn_system, smoke). Wiring: child of main or autoload named SpawnSystem; joins group "spawn_system"; spawn points are Node3D in groups "spawn_red" and "spawn_blue".
- D03 mode_tdm.gd: done, gated on linux (import, test_mode_tdm, smoke). Wiring: child of main for a TDM match, call start_match(); joins groups "game_mode" and "mode_tdm"; listens to "kill", "player_killed" and "match_time_up" on group "game_events".
- D04 range_bot.gd: done, gated on linux (import, test_range_bot, smoke). Wiring: new() and add as a child of the firing range or main, then set_patrol_path(Path3D) or set the patrol_path_node export; joins groups "range_bots" and "damageable".
- D05 profile_store.gd: done, gated on linux (import, test_profile_store, smoke). Wiring: autoload named ProfileStore or child of main; joins group "profile_store"; saves to user://profile.json, schema version 2 with a v1 migration.
- D06 stats_tracker.gd: done, gated on linux (import, test_stats_tracker, smoke). Wiring: autoload named StatsTracker or child of main; joins group "stats_tracker"; listens to group "game_events" signals (kill, weapon_fired, shot_hit, wall_run_ended, slide_started, mantled, match_started, match_ended); saves through group "profile_store" when present.
- D07 leaderboard_client.gd: done, gated on linux (import, test_leaderboard_client, smoke). Wiring: autoload named LeaderboardClient or child of main; joins group "leaderboard_client"; mock_mode on by default, no keys.
- D08 ghost_replay.gd: done, gated on linux (import, test_ghost_replay, smoke). Wiring: child of main or a run course; joins group "ghost_replay"; records group "player" at 20 Hz, auto starts and stops on "run_started" and "run_finished" from group "game_events"; saves to user://ghosts/.
- D09 ping_system.gd: done, gated on linux (import, test_ping_system, smoke). Wiring: child of main; joins group "ping_system"; registers a "ping" action on the middle mouse button if none exists; viewer is group "player".
- D10 team_light_rig.gd: done, gated on linux (import, test_team_light_rig, smoke). Wiring: TeamLightRig.attach(character, team) or add as a child of a character; joins group "team_light_rigs"; follows team_changed from group "team_manager" and flickers on the character's "damaged" or "took_damage" signal.
- D11 duet-architecture.md: done, gated on linux (import, test_duet_architecture, smoke). Wiring: documentation only, nothing to wire.
- Review pass: done, gated on linux (all eleven duet tests and smoke). spawn_system, mode_tdm and ghost_replay now connect to game_events nodes added later; team_manager auto assign keeps an existing member's team; profile_store creates missing folders on save. Wiring unchanged.
- D12 tablet/page_loadout.gd: done, gated on linux (import, test_page_loadout, smoke). Wiring: child of the wrist tablet SubViewport root, or hosted by tablet_pages.gd; joins group "tablet_pages"; saves [primary, secondary, tactical] ids through group "profile_store".
- D13 tablet/page_stats.gd: done, gated on linux (import, test_page_stats, smoke). Wiring: child of the wrist tablet SubViewport root, or hosted by tablet_pages.gd; joins group "tablet_pages"; reads group "stats_tracker", profile_store section "range_times" ({course_id: ms}), group "run_timer" and "run_finished" from group "game_events".
- D14 tablet/page_map.gd: done, gated on linux (import, test_page_map, smoke). Wiring: child of the wrist tablet SubViewport root, or hosted by tablet_pages.gd; joins group "tablet_pages"; draws groups "player", "objectives", "map_markers", "spawn_red", "spawn_blue", "player_spawn", "range_bots", "map_geometry" and pings from group "ping_system". Hub sketch layout is a guess from hub_builder (red west, blue east, parkour north, range south).
- D15 fx/nanobot_assembly.gd: done, gated on linux (import, test_nanobot_assembly, smoke). Wiring: none needed; call NanobotAssembly.assemble(node) or disassemble(node) via preload, or add as a child and call play(target, reverse); joins group "nanobot_fx".
- D16 hub/neon_signs.gd: done, gated on linux (import, test_neon_signs, smoke). Wiring: add "res://scripts/hub/neon_signs.gd" to main PARTS after hub_builder (or child of the hub); joins group "neon_sign_builder"; builds a red set on the west wall and a blue set on the east wall, signs join group "neon_signs".
- KB: merged origin/kb once (ffeb003) as Ethan asked; from D17 on each job also updates docs/kb (job board, decisions, architecture groups, questions).
- D17 ai/bot_nav.gd: done, gated on linux (import, test_bot_nav, test_range_bot, smoke). Wiring: child of the firing range or main; joins group "bot_nav"; reads groups "bot_waypoints" and "bot_cover"; drive(bot) gives range bots routes. range_bot.gd set_patrol_path gained an optional snap argument (default unchanged). page_stats.gd now also reads the one argument run_finished(time_ms) form.
- D18 match/team_score_banner.gd: done, gated on linux (import, test_team_score_banner, smoke). Wiring: PARTS entry "res://scripts/match/team_score_banner.gd" (or child of main when a match starts); joins group "team_score_banner"; follows group "mode_tdm" signals, falls back to group "match_timer" tick.
- D19 net/leaderboard_mock.gd: done, gated on linux (import, test_leaderboard_mock, test_leaderboard_client, smoke). Wiring: PARTS entry "res://scripts/net/leaderboard_mock.gd" (or autoload LeaderboardMock); joins group "leaderboard_mock". leaderboard_client.gd in mock_mode now routes requests to it when present and keeps its in-memory fallback otherwise.
- D20 duet-handoff.md: done, gated on linux (import, test_duet_handoff, smoke). Wiring: documentation only; lists each Duet file, suggested PARTS order and known gaps.
- D31 game/duet_event_bridge.gd (proposed as D21, renumbered after Ethan's priority batch took D21 to D28): done, gated on linux (import, test_duet_event_bridge, test_stats_tracker, smoke). Wiring: PARTS entry "res://scripts/game/duet_event_bridge.gd"; joins groups "game_events" and "duet_event_bridge". Also fixes stats_tracker: a null killer now counts as the local player, as the signal contract says.
- D21 game/soldier_body.gd: done, gated on linux (import, test_soldier_body, smoke). Wiring: preload helper, not a PARTS entry; joins group "soldier_bodies". 420 triangles, 19 humanoid bones named as in SkeletonProfileHumanoid, helmet with visor, emissive red or blue strips through set team, set_first_person hides the head and neck but keeps their shadow.
- D22 game/anim_controller.gd, game/anim_clips.gd, game/anim_tuning.gd: done, gated on linux (import, test_anim_controller, smoke). Wiring: preload helpers, not PARTS entries; add the controller as a child of a soldier body and call follow(player) or update(inputs, delta); joins group "anim_controllers". Thirteen code clips; roll and slide_kick come in D25. Optional real clips load by state name from res://assets/local/anims/ (git-ignored).
- D23 game/fp_body.gd: done, gated on linux (import, test_fp_body, test_anim_controller, smoke with the new PARTS line). Wiring: PARTS entry "res://scripts/game/fp_body.gd" after the player (added to main.gd PARTS as Ethan allowed); joins group "fp_body". Crouch is deeper and the slide reclines more in anim_clips.gd so the body fits the low eye heights.
- Contract alignment (2026-12-13 9:58 PM ET): D21 to D23 files moved to scripts/game/, controller reads the anim state contract, bodies get visual layers 19 and 20, fp_body uses player.attach_body when present, rig shortened to eye 1.6. Event bridge renumbered D37; own queue D38 to D43.
- D24 game/viewmodel_arms.gd: done, gated on linux (import, test_viewmodel_arms, test_anim_controller, test_fp_body, smoke with the new PARTS line). Wiring: PARTS entry "res://scripts/game/viewmodel_arms.gd" after the gun (added to main.gd PARTS); joins group "viewmodel_arms". anim_tuning.gd now reads WALK_SPEED, SPRINT_SPEED, MANTLE_LOW and GUN_RELOAD from tuning.gd (answer to the tuning numbers question).
- Loadout fix (Ethan's 10:00 PM ET decision): tablet/page_loadout.gd now has four slots, primary, sidearm, blade, tactical, with a new blade catalog (mono_blade, machete, karambit); old three id loadouts load safely. Gated on linux (import, test_page_loadout, smoke).
- Realistic rework (00-vision.md, Ethan's 10:06 PM ET art direction): new game/mesh_kit.gd and game/soldier_armor.gd; soldier_body.gd rebuilt as a realistic base body with swappable armor (helmet, torso, arms, legs), PBR materials and team accents; fp_body.gd hides armor on hidden bones through set_part_shadow_only; viewmodel_arms.gd rebuilt with beveled and round parts (octagonal handguard, round barrel and muzzle brake, curved mag, holo hood) and shaped sleeves, gloves and curved forearm guards. Gated on linux (import, test_soldier_body, test_fp_body, test_viewmodel_arms, test_anim_controller, smoke) and checked in software rendered previews.
- Loadout blades follow 00-vision.md: combat_knife (default), katana, tactical_axe (no energy blade). Gated on linux (import, test_page_loadout, smoke).
- D25 game/anim_clips_parkour.gd and game/anim_parkour.gd: done, gated on linux (import, test_anim_parkour, test_anim_controller, test_fp_body, test_soldier_body, test_viewmodel_arms, smoke). Wiring: no PARTS entry; anim_controller.gd adds the roll and slide_kick clips and the AnimParkour layer (group "anim_parkour") to every body it drives.
- D26 (Dec 13): game/soldier_factory.gd (group soldier_factory, build_soldier, attach_to) and game/anim_aim.gd (upper body aim layer), test tests/duet/test_soldier_factory.gd. Guess: remote players feed the same contract dict; weapon in the hand waits for D31.
- D27 (Dec 13): game/anim_debug_viewer.gd on F12 with test tests/duet/test_anim_debug_viewer.gd. Guess: the viewer leaves player input running while open (only right drag, wheel and Page Up/Down are taken).
- Inbox M3 (Dec 13): concept book in docs/kb/concept-book/ (six pages, links only). Inbox M2: D37 and D38 tablet jobs queued after D28.
- D28 (Dec 13): gate test tests/duet/test_anim_all_states.gd, animation section in godot/docs/duet-architecture.md, optional anim state keys in docs/kb/02-architecture.md, handoff item 13.
- Inbox M4 and M5 (Dec 13): Retro rendering and nearest filtering wording removed from Duet files, D39 to D41 queued, own jobs moved to D90 to D96, concept book points at docs/kb/concept/.
- D37 (Dec 13): game/tablet_arm.gd, wrist tablet arm for c52, test tests/duet/test_tablet_arm.gd, question 20261213-2245-duet-tablet-arm.md.

## D38 tablet pages (2026-12-13T22:52:08-05:00)
page_loadout rebuilt for the four slots, page_stats and page_map resized to fill the 1280 x 800 tablet viewport, keys and mouse per the page contract. Tests: test_page_loadout, test_page_stats, test_page_map (gated on linux).

## D39 first person shading (2026-12-13T22:57:55-05:00)
New game/duet_materials.gd (realistic presets) and game/fp_shading.gd (applies them to the viewmodel, the first person body and the tablet arm, layer 18, wall lowering). Test: test_fp_shading (gated on linux). No renders.

## D40 soldier shading (2026-12-13T23:01:49-05:00)
New game/soldier_shading.gd: realistic materials, team rim and damage flash for third person soldiers. Test: test_soldier_shading (gated on linux). D97 queued for the bot's tablet framing answer.

## D41 visual cleanup and checks (2026-12-13T23:02:53-05:00)
No retro wording or nearest filtering left in godot/scripts/game. New test test_visual_rules (gated on linux). Lighting note in duet-architecture.md.

## D97 tablet hologram socket (2026-12-13T23:05:04-05:00)
HoloSocket, holo_progress, holo_size on tablet_arm.gd; raised wrist device moved low and left. Test: test_tablet_arm updated (gated on linux).

## D29 hit reactions and deaths (2026-12-13T23:09:24-05:00)
New game/anim_reactions.gd (flinch, stagger, five deaths, fade hand off) with a PARTS manager. Test: test_anim_reactions (gated on linux).

## D30 anim event bus (2026-12-13T23:13:37-05:00)
New game/anim_events.gd with clip markers, reload timeline, shells, weapon raise and lower, landings and floor surfaces. Test: test_anim_events (gated on linux).

- D31 (Dec 13, 11:21 PM ET): third person weapon models in game/weapon_models.gd, test tests/duet/test_weapon_models.gd. Tris 1.8k to 4.5k per weapon. soldier_factory now adds the weapon after the layer change; test_visual_rules checks held weapons as their own item.

- c95 (inbox M9, Dec 13, 11:26 PM ET): viewmodel overlay pass in game/viewmodel_camera.gd, test tests/duet/test_viewmodel_camera.gd. Sight dot preset now team coloured. Viewmodel flash tuning 6 energy, 6 m, 0.05 s.

- c50 (inbox M10, Dec 13, 11:27 PM ET): tablet device, maths, screen shader and status page under scripts/tablet/, test tests/duet/test_tablet_device.gd. wrist_tablet.gd untouched.

- c51 (inbox M11, Dec 13, 11:31 PM ET): tablet_ui shell in scripts/tablet/tablet_ui.gd, unit test tests/unit/test_tablet_ui_shell.gd run by tests/duet/test_duet_units.gd.

- c52 (inbox M12, Dec 13, 11:34 PM ET): tablet rig and background blur, test tests/duet/test_tablet_rig.gd. Device screen sits on its origin when the frame is hidden.

- c53 (inbox M13, Dec 13, 11:37 PM ET): game flow and ready room under scripts/flow/, tests tests/unit/test_game_flow.gd and tests/duet/test_ready_room.gd. main.gd hook left to its owner.

- c54 (inbox M14, Dec 13, 11:41 PM ET): play transition, screen_wipe and leave match in scripts/flow/, test tests/unit/test_play_flow.gd (5 tests).

- c55 (inbox M15, Dec 13, 11:44 PM ET): in game tablet part scripts/tablet/tablet_ingame.gd, test tests/unit/test_tablet_ingame.gd (5 tests). Not in PARTS until wrist_tablet.gd is swapped by its owner.

- c56 (inbox M16, Dec 13, 11:46 PM ET): page_registry.gd, tablet_messages_feed.gd (PARTS line), settings at boot and --tablet-tour in game_flow; tests tests/unit/test_tablet_page_wiring.gd and tests/duet/test_tablet_tour.gd.

- c57 (inbox M17, Dec 13, 11:47 PM ET): visor HUD part scripts/ui/visor_hud.gd and shaders/visor.gdshader (PARTS line), test tests/unit/test_visor_hud.gd.

- s00_M5102 (inbox M18, Dec 13, 11:49 PM ET): settings store and applier scripts/tablet/settings_store.gd, test tests/unit/test_settings_store.gd.

- s00_M5103 (inbox M19, Dec 13, 11:50 PM ET): slot card widget scripts/tablet/slot_card.gd, test tests/unit/test_slot_card.gd.

- s00_M5104 (inbox M20, Dec 13, 11:51 PM ET): controls settings page scripts/tablet/page_settings_controls.gd, test tests/unit/test_page_settings_controls.gd.

- s00_M5105 (inbox M21, Dec 13, 11:52 PM ET): leaderboards page scripts/tablet/page_leaderboards.gd, test tests/unit/test_page_leaderboards.gd.

- s00_M5106 (inbox M22, Dec 13, 11:53 PM ET): objectives page scripts/tablet/page_objectives.gd, test tests/unit/test_page_objectives.gd. The tablet tour now opens 6 pages on this branch.

- D32 (Dec 13, 11:56 PM ET): body_assembly.gd and shaders/body_assembly.gdshader, particles only mode on nanobot_assembly.gd, test tests/duet/test_body_assembly.gd.

- D33 (Dec 13, 11:59 PM ET): ledge hang layer scripts/game/anim_ledge.gd, added by anim_controller next to anim_parkour, test tests/duet/test_anim_ledge.gd.

- D34 (Dec 14, 12:01 AM ET): animation LOD scripts/game/anim_lod.gd (PARTS line), test tests/duet/test_anim_lod.gd with 12 soldiers.
