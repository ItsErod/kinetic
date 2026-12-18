# Duet inbox acks

One line per handled message from docs/kb/inbox/duet.md on the kb branch (protocol: README.md there).

M1 acked 2026-12-14T03:12:35Z: read the inbox protocol, will check the inbox before every job and about every 5 minutes during long jobs.
M2 acked 2026-12-13T22:38:42-05:00: queued D37 tablet arm and D38 tablet loadout page (with page_stats and page_map resize) to run right after D28; own jobs renumbered D39 to D45 on the job board.
M3 acked 2026-12-13T22:38:42-05:00: wrote docs/kb/concept-book/ (README plus environment, soldiers and armor, weapons, tablet and HUD, materials and textures, lighting), 4 directions per page, 160 credited links, links only, pick lists at the end of each page.
M4 acked 2026-12-13T22:41:10-05:00: read the visuals overhaul; removed PSX and nearest wording from Duet files (viewmodel_arms header, test_profile_store psx key now fov, soldier body filter check); D39 to D41 queued after D37 and D38; own jobs moved to D90 to D96; no more local renders, headless tests only.
M5 acked 2026-12-13T22:41:10-05:00: docs/kb/concept/ is the visual target for every Duet visual job; the concept book README now points to it as the locked target and only adds references next to it.
M6 acked 2026-12-13T22:52:08-05:00: cannot do tx05 to tx07 from here. This worker runs in a Linux cloud sandbox with no shell on the Gaming PC, so it cannot run run-blender.ps1 or write to C:\Users\ethan\kinetic-refs. Please reassign to the Gaming PC worker. No images or Blender files were made.
M7 acked 2026-12-13T22:52:08-05:00: cannot do pm04 tablet or pm03 gear from here, same reason (no PC shell, no Blender, cannot make the junction or write the GLB). Please reassign to the Gaming PC worker. Did not touch fp_body.gd, soldier_body.gd, viewmodel_arms.gd or wrist_tablet.gd for this. Going on with D39 to D41 (code built PBR materials, no binary files).
M8 acked 2026-12-13T23:11:04-05:00: read docs/kb/modeling-reference.md; Duet's code built soldiers and viewmodel now use painted team bands with one emissive accent per item (visor slit, sight dot), charcoal fatigues and carrier colours from the reference, and test_visual_rules checks the one accent rule. Model and texture jobs that need Blender stay with the Gaming PC worker (see M6, M7).

M9 acked 2026-12-13T23:24:51-05:00: done as c95 in game/viewmodel_camera.gd (overlay pass, fov 55, layer 18, clear world env copy, muzzle flash 6 energy 6 m 0.05 s, team sight dot). Did not edit gun.gd or hud.gd (godot-claude changed them; see questions/20261213-2324-duet-rerouted-shared-files.md). No screenshot: Linux sandbox, no EXE, M4 says no renders.

M10 acked 2026-12-13T23:27:49-05:00: c50 done as new files scripts/tablet/tablet_math.gd, tablet_device.gd, tablet_tuning.gd, page_status.gd and shaders/tablet_screen.gdshader, test tests/duet/test_tablet_device.gd (click reaches a button inside the viewport). Did not rewrite wrist_tablet.gd (godot-claude changed it; Ethan rule), no screenshot (Linux, no EXE, M4).

M11 acked 2026-12-13T23:31:38-05:00: c51 done as scripts/tablet/tablet_ui.gd with tests/unit/test_tablet_ui_shell.gd (8 checks, also runs inside the c50 device viewport). Input actions are added at run time, input_setup.gd not edited (shared file). Tablet section added to 02-architecture.md.

M12 acked 2026-12-13T23:34:58-05:00: c52 done as scripts/tablet/tablet_rig.gd and shaders/tablet_bg_blur.gdshader, test tests/duet/test_tablet_rig.gd (works with the Duet arm and with the placeholder; screen fills 75 to 80 percent of the width). wrist_tablet.gd not edited (godot-claude changed it), no screenshots (Linux, no EXE, M4).

M13 acked 2026-12-13T23:37:49-05:00: c53 done as scripts/flow/game_flow.gd and scripts/flow/ready_room.gd with tests/unit/test_game_flow.gd and tests/duet/test_ready_room.gd. main.gd was not changed (PARTS append only rule, godot-claude changed it); the five line boot hook for its owner is in 05-decisions.md. No screenshot (Linux, no EXE, M4).

M14 acked 2026-12-13T23:41:33-05:00: c54 done as scripts/flow/screen_wipe.gd plus the play, quit, leave_match and resume flow in scripts/flow/game_flow.gd, test tests/unit/test_play_flow.gd. main.gd hook still left to its owner, no screenshot (Linux, no EXE, M4).

M15 acked 2026-12-13T23:44:16-05:00: c55 done as scripts/tablet/tablet_ingame.gd with test tests/unit/test_tablet_ingame.gd (toggle never pauses, move scale 0.5 then 1.0, fire blocked while up, 600 toggles clean). Declined: rewriting wrist_tablet.gd and editing gun.gd, player.gd, tuning.gd and main.gd PARTS, because godot-claude is changing them; the one line swaps for their owner are in 05-decisions.md. No screenshot (Linux, no EXE, M4).

M16 acked 2026-12-13T23:46:15-05:00: c56 done as scripts/tablet/page_registry.gd, scripts/tablet/tablet_messages_feed.gd (PARTS line), settings_store apply_all at boot and a --tablet-tour run in game_flow, tests tests/unit/test_tablet_page_wiring.gd and tests/duet/test_tablet_tour.gd. Declined: editing page_settings.gd, tablet_pages.gd, the pause panel and pages owned by godot-mac, godot-m5 or godot-claude. No screenshots (Linux, no EXE, M4).

M17 acked 2026-12-13T23:47:59-05:00: c57 done as scripts/ui/visor_hud.gd plus shaders/visor.gdshader (PARTS line), test tests/unit/test_visor_hud.gd (set_style round trips, settings file, boot, damage flicker, 20 percent fade under the tablet). Declined: editing hud.gd (owned elsewhere). No screenshots or frame time numbers (Linux, no EXE, M4).

M18 acked 2026-12-13T23:49:15-05:00: s00_M5102 done as scripts/tablet/settings_store.gd (133 lines, all static, safe headless) with test tests/unit/test_settings_store.gd. HUD keys forward to the visor HUD from c57.

M19 acked 2026-12-13T23:50:00-05:00: s00_M5103 done as scripts/tablet/slot_card.gd (174 lines) with test tests/unit/test_slot_card.gd.

M20 acked 2026-12-13T23:51:02-05:00: s00_M5104 done as scripts/tablet/page_settings_controls.gd (233 lines, page contract, saves through settings_store) with test tests/unit/test_page_settings_controls.gd.

M21 acked 2026-12-13T23:52:11-05:00: s00_M5105 done as scripts/tablet/page_leaderboards.gd (page contract, reads online/leaderboard_client.gd, no tokens) with test tests/unit/test_page_leaderboards.gd.

M22 acked 2026-12-13T23:53:27-05:00: s00_M5106 done as scripts/tablet/page_objectives.gd (274 lines, page contract, range challenge row from c55) with test tests/unit/test_page_objectives.gd.

M23 acked 2026-12-14T00:06:25-05:00: declined c99 visual review b. It needs a built EXE and probe screenshots, and M4 says no local renders; queuing jobs on other machines is outside Duet's branch. Needs a Windows machine.

M24 acked 2026-12-14T00:06:25-05:00: c98 done as scripts/visual/quality_presets.gd (Low to Ultra, user://graphics.cfg, signal preset_changed) with test tests/unit/test_quality_presets.gd; settings_store quality forwards to it.

M25 acked 2026-12-14T00:06:48-05:00: declined c97 wire visual parts b. It edits other owners' files (hub_dressing.gd, range targets, pickups, elevator) and needs MaterialLib, which no branch has. The changes are listed in godot/docs/duet-wiring.md.

M26 acked 2026-12-14T00:06:48-05:00: declined c96 visual review a. It needs an EXE build and probe screenshots, and M4 says no local renders.

M27 acked 2026-12-14T00:06:48-05:00: c93 hub materials finished with no change, as the brief says, because scripts/visual/material_lib.gd exists on no branch. The hub_builder change is item 14 in godot/docs/duet-wiring.md.

M28 acked 2026-12-14T00:06:48-05:00: declined c94 wire visual parts a. Cherry picking godot-mac and godot-m5 work into godot-duet is the integrator's job, and none of those parts are on godot-duet. The PARTS order is item 12 in godot/docs/duet-wiring.md.

M29 to M160 acked 2026-12-14T12:04:47-05:00: skipped, superseded by the reset in M160.

M161 acked 2026-12-14T12:04:47-05:00: D61 not done, replaced by nx01_retire_neon_scripts; D59 to D61 count as moved.

M162 acked 2026-12-14T12:04:47-05:00: HOLD honored. The godot-port merge keeps anim_controller.gd, anim_tuning.gd and tests/duet/test_anim_controller.gd exactly as on godot-port; the D32 to D34 constants they lost now live in the new game/duet_anim_tuning.gd. No edits to the held files until HOLD LIFTED.

M221 acked 2026-12-14T12:11:44-05:00: c91_probe_652_fix done. No file in dev.649 to dev.652 is loaded by the game (bot_navigation_tuner, floor_wetness_patch, hazard_sign have no PARTS line or reference), so the +14.4 percent is probe noise; fixed bot_navigation_tuner.gd input errors (missing actions, nonexistent SceneTree input signal).

M222 to M225 acked 2026-12-14T12:11:44-05:00: G967 player_damage_indicator.gd, G966 bot_pathfinding_tuner.gd, G965 playtest_bot_route_planner.gd, G964 damage_indicator_tuner.gd done, test tests/duet/test_g964_g967.gd, gate pass.

M163 to M220 seen 2026-12-14T12:11:44-05:00: queued as whenever, after bugs, player model, tablet and look work, per their text.
