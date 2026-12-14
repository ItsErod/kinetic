# Job board

Single source of truth for every worker's queue. Grouped by worker. Each worker edits only its own section, so edits never conflict.
The KINETIC bot keeps the Claude Code, Gaming PC (formerly Strata), M1 and M5 sections current and mirrors them into those workers' real queues.
Claude Duet keeps its own sections current (the existing Claude Duet section and the new queue section just above it).
Snapshot: Dec 13, 2026, 9:55 PM ET.

Statuses: `queued`, `in progress`, `done, awaiting review` (on the worker branch), `merged` (on godot-port),
`merged to godot-claude` (passed review, reaches godot-port on the next fast-forward), `failed, needs redo`, `skipped (duplicate)`, `dropped`, `blocked (see questions/<file>)`.

Before you start a job, search this file for the file path it creates. If another worker already has it,
skip it and note `dropped (duplicate of <id>)`. Full brief text for every new job is in [briefs/](briefs/README.md).

## Ethan priority tags

Ethan's order, set Dec 13, 2026. Work on a lower number first when you have a choice.

| Tag | Priority |
| --- | --- |
| P0 visuals | Visuals overhaul, Ethan's top priority (Dec 13, 10:16 PM): make the game look good, realistic Mirror's Edge style with real PBR and GI lighting. Priority 0 on every queue, alternating with the wrist tablet jobs. Plan: [briefs/visuals-overhaul.md](briefs/visuals-overhaul.md) |
| P1 animations | Animations and full player models (Claude Duet owns the core in godot/scripts/game/) |
| P2 movement | Fun movement loop, Mirror's Edge feel: wallrun, slide hop, mantle and vault first |
| P3 range | Range that feels good, scored on fastest time |
| P4 carbine | Carbine that feels like the CoD M4 |
| P5 team deathmatch | First match: team deathmatch against bots that parkour |
| P6 look | Superseded by P0 visuals. Old text: low poly with clean modern lighting. Low poly and PSX are removed. Red west and blue east stays |
| P7 sound | Gun and movement sounds first |
| P8 build info | In-game version tag in a corner, whats new popup on launch, what to test list per build |
| P9 feedback | F9 feedback key: screenshot plus player position and state to a local folder, pushed to bots.erod.dev |
| P10 frame stats | Frame time stats uploaded to the bot site |
| P11 playtest bot | Playtest bot that runs a scripted hub route and replays Ethan's recorded runs |
| infra | Support work that is not an Ethan priority by itself |

## Visuals overhaul (P0, added Dec 13, 10:35 PM ET by the KINETIC bot)

Run these before anything else on every machine. Full text: [briefs/visuals-overhaul.md](briefs/visuals-overhaul.md). Claude alternates visual and wrist tablet chunks. New files only for the small workers.
Statuses live in each worker's section below; the table here is the index.

| Job | Title | Machine | Status |
| --- | --- | --- | --- |
| c90_v01_remove_psx | Remove the PSX and low poly render mode completely | Claude Code | queued |
| c91_v02_render_settings | Rendering quality settings in project.godot | Claude Code | queued |
| c92_v03_world_look | One owner for the environment: realistic sky, tonemap, exposure, GI, fog | Claude Code | queued |
| c93_v04_hub_materials | Replace flat colored boxes with PBR materials in the hub | Claude Code | queued |
| c94_v05_wire_visual_parts_a | Wire the new visual parts (pass A) and merge the environment pieces | Claude Code | queued |
| c95_v06_viewmodel_shading | First person weapon and arm shading and viewmodel rendering | Claude Code | queued |
| c96_v07_visual_review_a | Visual review pass A (probe screenshots against the target look) | Claude Code | queued |
| c97_v08_wire_visual_parts_b | Wire visual parts (pass B) and apply materials to props | Claude Code | queued |
| c98_v09_quality_presets | Graphics quality presets (Low, Medium, High, Ultra) on the tablet settings | Claude Code | queued |
| c99_v10_visual_review_b | Visual review pass B and the next fix wave | Claude Code | queued |
| s000_V01_fetch_pbr_textures | Tool: download CC0 PBR texture sets and a dusk HDRI | Gaming PC | queued |
| s000_V02_material_lib | Material library with real texture sets and a procedural fallback | Gaming PC | queued |
| s000_V03_decal_grime | Grime, scuffs and wear decals for the battle tested facility | Gaming PC | queued |
| s000_V04_hub_columns | Structural columns and ceiling beams for the hub | Gaming PC | queued |
| s000_V05_hub_catwalks | Catwalks and railings along the hub walls | Gaming PC | queued |
| s000_V06_hub_pipes_trays | Pipes, cable trays and vents along walls and ceiling | Gaming PC | queued |
| s000_V07_hub_doorways | Doorways, shutters and signed bulkheads | Gaming PC | queued |
| s000_V08_hub_cover_props | Realistic cover: barriers, crates, jersey blocks, stacked pallets | Gaming PC | queued |
| s000_V09_reflection_rig | Reflection probes for the hub | Gaming PC | queued |
| s000_V10_area_lights | Light rig per area with red and blue rim and accent light | Gaming PC | queued |
| G201 | Floor markings generator | M1 Pro | queued |
| G202 | Reusable panel light | M1 Pro | queued |
| G203 | Ambient dust motes | M1 Pro | queued |
| G204 | Puddle decals | M1 Pro | queued |
| G205 | Team trim helper | M1 Pro | queued |
| G206 | Subtle lens effects (vignette, film grain, tiny chromatic edge) | M1 Pro | queued |
| G207 | Hazard stripe generator | M1 Pro | queued |
| G208 | Facility stencils and floor numbers | M1 Pro | queued |
| G209 | Fake light shafts for spotlights | M1 Pro | queued |
| M5201 | Triplanar PBR shader material with wear mask | M5 Pro | queued |
| M5202 | Wet surface material with puddle mask and rain ripples | M5 Pro | queued |
| M5203 | Realistic dusk sky builder | M5 Pro | queued |
| M5204 | Camera attributes helper (auto exposure, subtle depth of field) | M5 Pro | queued |
| M5205 | Weapon materials with wear | M5 Pro | queued |
| M5206 | Armor, fabric, rubber and visor materials for soldiers and arms | M5 Pro | queued |
| M5207 | Volumetric fog zones per area | M5 Pro | queued |
| M5208 | Team emissive materials with correct energy and optional flicker | M5 Pro | queued |
| M5209 | Soft contact shadow blobs under props | M5 Pro | queued |
| D39 | First person body and viewmodel shading | Duet | queued (inbox) |
| D40 | Soldier realistic PBR, team rim light | Duet | queued (inbox) |
| D41 | Remove low poly and PSX leftovers, no nearest filtering | Duet | queued (inbox) |

## Claude Code (PC, branch godot-claude, integrator)

Chunks c01 to c20, then c21 to c42 (loaded Dec 13, 9:50 PM ET), then up to 10 self-proposed jobs until 9:30 AM ET Dec 14, plus the review and merge pass.
Order inside c21 to c42 follows Ethan's priorities and dependencies: anim support first (c21 to c23), movement feel (c24 to c26), Duet wiring passes (c27, c33, c42, they only wire what Duet has landed), range, carbine, bots and match flow, then sound, look, build info and tester tools.
Duet owns the animation system itself. Claude only exposes the data (anim state contract in 05-decisions.md) and wires Duet's parts.

| Job | Title | Ethan priority | Status | Commit or notes |
| --- | --- | --- | --- | --- |
| c01 | PSX post process | P6 look | done | 1fe2bf1 |
| c02 | Hub graybox | P6 look | done | a9a8a1e |
| c03 | Player basic movement | P2 movement | done | 44f11b2 |
| c04 | Slide | P2 movement | done | 843063f |
| c05 | Wall run | P2 movement | done | f12eafd |
| c06 | Mantle | P2 movement | done | d12769c |
| c07 | Range targets | P3 range | done | ee7cb7b |
| c08 | Carbine (gun) | P4 carbine | done | edbbec6 |
| c09 | Wrist tablet | P8 tablet | done | 1358e1d |
| c10 | PSX meshes and props | P6 look | done | 5e0db52 |
| c11 | Integration (PARTS wiring) | infra | done | 428bd58 |
| c12 | Wire F5 debug menu and the M1 and M5 scripts | infra | done |  |
| c13 | HUD | P4 carbine | done |  |
| c14 | Pause and settings menu | infra | done |  |
| c15 | Red and blue neon lighting pass | P6 look | done |  |
| c16 | Movement feel (slide hop, wall jump, landing dip, sprint FOV) | P2 movement | in progress |  |
| c17 | Carbine feel (recoil, ADS, tracers, reload) | P4 carbine | in progress |  |
| c18 | Audio (procedural gun, footsteps, rain) | P7 sound | queued |  |
| c19 | Timed range challenge loop | P3 range | queued |  |
| c20 | Boot flow and loading screen | P8 build info | queued |  |
| c21 | Player anim state contract and event signals | P1 animations | queued | brief: c21_anim_state_contract; main file godot/scripts/player/player.gd |
| c22 | Gun anim state, inspect key and viewmodel hooks | P1 animations | queued | brief: c22_gun_anim_state; main file godot/scripts/weapons/gun.gd |
| c23 | Player body attach point and camera layers | P1 animations | queued | brief: c23_body_layers_attach; main file godot/scripts/player/player.gd |
| c24 | Wall run feel, Mirror's Edge style | P2 movement | queued | brief: c24_wallrun_feel; main file godot/scripts/player/abilities/wallrun.gd |
| c25 | Fast vault and mantle polish | P2 movement | queued | brief: c25_vault_mantle; main file godot/scripts/player/abilities/vault.gd |
| c26 | Parkour movement course in the hub | P2 movement | queued | brief: c26_movement_course; main file godot/scripts/hub/parkour_course.gd |
| c27 | Wire Duet's animation parts (pass A) | P1 animations | queued | brief: c27_duet_anim_wiring_a; main file godot/scripts/main.gd |
| c28 | Range challenge scored on fastest time | P3 range | queued | brief: c28_range_time_attack; main file godot/scripts/game/range_challenge.gd |
| c29 | Carbine feel pass 2 (CoD M4 target) | P4 carbine | queued | brief: c29_carbine_m4_pass2; main file godot/scripts/weapons/gun.gd |
| c30 | Player health, damage and death | P5 team deathmatch | queued | brief: c30_player_health_combat; main file godot/scripts/player/player.gd |
| c31 | Bot waypoint graph for the hub | P5 team deathmatch | queued | brief: c31_bot_waypoints; main file godot/scripts/bots/waypoint_graph.gd |
| c32 | Bot agent body, health and anim state | P5 team deathmatch | queued | brief: c32_bot_agent; main file godot/scripts/bots/bot_agent.gd |
| c33 | Wire Duet's animation parts (pass B) | P1 animations | queued | brief: c33_duet_anim_wiring_b; main file godot/scripts/main.gd |
| c34 | Bot brain for team deathmatch | P5 team deathmatch | queued | brief: c34_bot_brain; main file godot/scripts/bots/bot_brain.gd |
| c35 | Bots that parkour | P5 team deathmatch | queued | brief: c35_bot_parkour; main file godot/scripts/bots/bot_parkour.gd |
| c36 | Bot manager: team deathmatch bots | P5 team deathmatch | queued | brief: c36_bot_manager_tdm; main file godot/scripts/bots/bot_manager.gd |
| c37 | Team deathmatch match flow | P5 team deathmatch | queued | brief: c37_tdm_match_flow; main file godot/scripts/ui/wrist_tablet.gd |
| c38 | Sound integration pass (guns and movement first) | P7 sound | queued | brief: c38_sound_integration; main file godot/scripts/audio/sfx.gd |
| c39 | Dusk sky and city skyline backdrop | P6 look | cancelled Dec 14 (no neon) | brief: c39_skyline_backdrop; main file godot/scripts/hub/skyline_backdrop.gd |
| c40 | Version tag, whats new and what to test wiring | P8 build info | queued | brief: c40_build_info_wiring; main file godot/scripts/main.gd |
| c41 | Wire F9 feedback, frame stats, playtest bot and gate stages | P9 P10 P11 | queued | brief: c41_feedback_perf_playtest_wiring; main file godot/tools/gate.ps1 |
| c42 | Wire Duet's animation parts (pass C) and final check | P1 animations | queued | brief: c42_duet_anim_wiring_c; main file godot/scripts/main.gd |
| c50 | Tablet device: 3D screen, SubViewport and raycast input | P8 tablet (Ethan top 2) | queued | brief: c50_tablet_device, see briefs/tablet.md |
| c51 | TabletUI shell: menu stack, page registry, navigation | P8 tablet (Ethan top 2) | queued | brief: c51_tablet_ui_shell, see briefs/tablet.md |
| c52 | Tablet rig: forearm, wrist socket, raise and lower, sway | P8 tablet (Ethan top 2) | queued | brief: c52_tablet_rig, see briefs/tablet.md |
| c53 | Ready room boot scene and game flow | P8 tablet (Ethan top 2) | queued | brief: c53_ready_room_boot, see briefs/tablet.md |
| c54 | Play transition into the hub, and return to menu | P8 tablet (Ethan top 2) | queued | brief: c54_play_transition_hub, see briefs/tablet.md |
| c55 | In game tablet: Tab opens the tablet with match tabs | P8 tablet (Ethan top 2) | queued | brief: c55_tablet_ingame, see briefs/tablet.md |
| c56 | Wire every tablet page into the registry and flows | P8 tablet (Ethan top 2) | queued | brief: c56_tablet_page_wiring, see briefs/tablet.md |
| c57 | Visor HUD: Fallout 4 power armor and Iron Man style, customizable colours | P8 tablet (Ethan top 2) | queued | brief: c57_visor_hud, see briefs/tablet.md |

## Gaming PC (formerly Strata, local model on the PC, branch godot-strata)

Local model, slow but steady (about 13 minutes per job). Small tests, tools and docs only. Another helper is restarting the driver.
The driver reads briefs\s*.md once when it starts, so s13 and up are picked up the next time the driver starts (it exits after s12).

| Job | Title | Ethan priority | Status | Commit or notes |
| --- | --- | --- | --- | --- |
| s01 | Unit test runner (tests/run_tests.gd) | P11 playtest bot | in progress (rerun, first commit failed) | files on the PC, briefs/s01*.md |
| s02 | Tuning tests | P2 movement | queued | files on the PC, briefs/s02*.md |
| s03 | Ability tests | P2 movement | queued | files on the PC, briefs/s03*.md |
| s04 | Gun tests | P4 carbine | queued | files on the PC, briefs/s04*.md |
| s05 | Range target tests | P3 range | queued | files on the PC, briefs/s05*.md |
| s06 | Perf overlay (F3) | P10 frame stats | queued | files on the PC, briefs/s06*.md |
| s07 | Math utility | infra | queued | files on the PC, briefs/s07*.md |
| s08 | Timer utility | infra | queued | files on the PC, briefs/s08*.md |
| s09 | Input recorder | P11 playtest bot | queued | files on the PC, briefs/s09*.md |
| s10 | Docs linter tool | infra | queued | files on the PC, briefs/s10*.md |
| s11 | Architecture doc | infra | queued | files on the PC, briefs/s11*.md |
| s12 | Movement trail (F8) | P2 movement | queued | files on the PC, briefs/s12*.md |
| s13 | Unit test: health component | P5 team deathmatch | queued | godot/tests/unit/test_health_component.gd |
| s14 | Unit test: match state machine | P5 team deathmatch | queued | godot/tests/unit/test_match_state.gd |
| s15 | Unit test: weapon stats and recoil data | P4 carbine | queued | godot/tests/unit/test_weapon_data.gd |
| s16 | Unit test: object pool and cooldown manager | P1 support | queued | godot/tests/unit/test_pool_cooldown.gd |
| s17 | Unit test: checkpoint tracker and trigger volume | P2 movement | queued | godot/tests/unit/test_checkpoints.gd |
| s18 | Unit test: input actions registered | P2 movement | queued | godot/tests/unit/test_input_setup.gd |
| s19 | Unit test: input recorder | P11 playtest bot | queued | godot/tests/unit/test_input_recorder.gd |
| s20 | Tool: generate build_info.json | P8 build info | queued | godot/tools/gen_build_info.ps1 |
| s21 | Tool: feedback pusher | P9 feedback | queued | godot/tools/feedback_pusher.ps1 |
| s22 | Tool: frame stats pusher | P10 frame stats | queued | godot/tools/perf_pusher.ps1 |
| s23 | Tool: KB job board checker | P11 docs | queued | godot/tools/check_job_board.ps1 |
| s24 | Unit test: range scoring helper | P3 range | queued | godot/tests/unit/test_range_scoring.gd |
| s25 | Unit test: frame stats | P10 frame stats | queued | godot/tests/unit/test_frame_stats.gd |
| s26 | Unit test: feedback capture | P9 feedback | queued | godot/tests/unit/test_feedback_capture.gd |
| s27 | Unit test: bot helper maths | P5 team deathmatch | queued | godot/tests/unit/test_bot_helpers.gd |
| s28 | Unit test: animation maths helpers | P1 animations | queued | godot/tests/unit/test_anim_math.gd |
| s29 | Unit test: synth recipes | P7 sound | queued | godot/tests/unit/test_sfx_recipes.gd |
| s00_tab1 | Unit test: tablet math | P8 tablet (Ethan top 2) | queued | godot/tests/unit/test_tablet_math.gd, brief briefs\s00_tab1_test_tablet_math.md |
| s00_tab2 | Unit test: tablet menu stack | P8 tablet (Ethan top 2) | queued | godot/tests/unit/test_tablet_menu_stack.gd, brief briefs\s00_tab2_test_menu_stack.md |
| s00_tab3 | Unit test: every tablet page follows the contract | P8 tablet (Ethan top 2) | queued | godot/tests/unit/test_tablet_pages_contract.gd, brief briefs\s00_tab3_test_page_contract.md |
| s00_tab4 | Data: tablet facility logs | P8 tablet (Ethan top 2) | queued | godot/scripts/tablet/tablet_log_data.gd, brief briefs\s00_tab4_tablet_log_data.md |
| s00_tab5 | Doc: how to write a tablet page | P8 tablet (Ethan top 2) | queued | godot/docs/tablet-pages.md, brief briefs\s00_tab5_doc_tablet_pages.md |

## M1 Pro (qwen2.5-coder 14b, branch godot-mac)

Small self-contained UI and node scripts, one file each. G025, G027 skipped. G017 and G018 were already finished by M1 before the skip was loaded (see notes).
New jobs G032 to G041 run first (priority 4), G042 to G045 wait in the backlog folder with the older backlog.

| Job | Title | Ethan priority | Status | Notes |
| --- | --- | --- | --- | --- |
| G001 | Debug menu core (F5 autoload) | infra | merged | commit 33a5cfb |
| G001b | Debug menu core (F5 autoload), redo | infra | merged | commit 6e8e63f |
| G002 | Debug menu toggles | infra | merged | commit 4388e9a |
| G003 | Debug menu actions | infra | merged | commit a58e138 |
| G004 | HUD crosshair and ammo counter | P4 carbine | merged | commit 1a963d9 |
| G005 | Wrist tablet UI pages | P8 tablet | merged | commit 11ba06b |
| G006 | Settings menu | infra | merged | commit 2fed7dd |
| G007 | Pause menu | infra | merged | commit fe1ad03 |
| G008 | Audio bus setup | P7 sound | merged | commit 1590bf2 |
| G009 | Kill feed UI | P5 team deathmatch | merged | commit 66962ae |
| G010 | Scoreboard UI | P5 team deathmatch | merged | commit fb14b3e |
| G011 | Match timer | P5 team deathmatch | merged | commit 9283fd4 |
| G012 | Crosshair hit marker | P4 carbine | merged | commit 23707f2 |
| G013 | Footstep audio by surface | P7 sound | merged | commit 1d08f4a |
| G014 | Ammo pickup prop | P3 range | merged | commit e56318e |
| G015 | Respawn manager | P5 team deathmatch | merged | commit b7ebb2f |
| G016 | Team color helper | P6 look | merged | commit 6f38eb0 |
| G017 | Rain splash particles | P6 look | merged | commit dc15bff; duplicate of M5025; M1 finished it before the skip, review keeps the first one merged |
| G018 | Neon sign flicker | P6 look | merged | commit fa5355e; duplicate of M5016 and D16; M1 finished it before the skip, review keeps the first one merged |
| G019 | Sliding door prop | P2 movement | failed, needs redo |  |
| G020 | Elevator platform prop | P2 movement | done, awaiting review | commit 12e1daa |
| G021 | Training range score tracker | P3 range | in progress |  |
| G022 | Input rebinding UI | infra | queued | in backlog folder, promoted when the queue is empty) |
| G023 | FPS counter option | P10 frame stats | queued | in backlog folder, promoted when the queue is empty) |
| G024 | Loading screen tips | P8 build info | queued | in backlog folder, promoted when the queue is empty) |
| G025 | Floating damage numbers | P5 team deathmatch | skipped (duplicate) | skipped, duplicate of M5004 (damage numbers) |
| G026 | Speed lines overlay | P2 movement | queued | in backlog folder, promoted when the queue is empty) |
| G027 | Screen shake helper | P4 carbine | skipped (duplicate) | skipped, duplicate of M5010 (screen shake) |
| G028 | Ambient hub audio bed | P7 sound | queued | in backlog folder, promoted when the queue is empty) |
| G029 | Parkour split timer | P3 range | queued | in backlog folder, promoted when the queue is empty) |
| G030 | Damage vignette | P5 team deathmatch | queued | in backlog folder, promoted when the queue is empty) |
| G031 | World objective marker | P5 team deathmatch | queued | in backlog folder, promoted when the queue is empty) |
| G032 | Version tag | P8 build info | queued |  |
| G033 | Whats new popup | P8 build info | queued |  |
| G034 | What to test checklist | P8 build info | queued |  |
| G035 | Feedback toast | P9 feedback | queued |  |
| G036 | Frame time graph | P10 frame stats | queued |  |
| G037 | Speedometer | P2 movement | queued |  |
| G038 | Range timer HUD | P3 range | queued |  |
| G039 | UI sounds | P7 sound | queued |  |
| G040 | Wall run time arc | P2 movement | queued |  |
| G041 | Reload ring | P4 carbine | queued |  |
| G042 | Damage direction indicator | P5 team deathmatch | queued | in backlog folder, promoted when the queue is empty) |
| G043 | Objective compass | P5 team deathmatch | queued | in backlog folder, promoted when the queue is empty) |
| G044 | Playtest overlay | P11 playtest bot | queued | in backlog folder, promoted when the queue is empty) |
| G045 | Controls overlay | P8 build info | queued | in backlog folder, promoted when the queue is empty) |
| G101 | Tablet page: main menu | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_main_menu.gd, queue priority 1 |
| G102 | Tablet page: settings hub | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_settings.gd, queue priority 1 |
| G103 | Tablet page: graphics settings | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_settings_graphics.gd, queue priority 1 |
| G104 | Tablet page: audio settings | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_settings_audio.gd, queue priority 1 |
| G105 | Tablet page: placeholder | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_placeholder.gd, queue priority 1 |
| G106 | Tablet page: profile | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_profile.gd, queue priority 1 |
| G107 | Tablet page: messages | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_messages.gd, queue priority 1 |
| G108 | Tablet page: HUD colours | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_settings_hud.gd, queue priority 1 |

## M5 Pro (qwen3.8 27b, branch godot-m5)

Data, helpers, systems and effects. New jobs M5026 to M5055 are ordered by Ethan priority (the queue priority number is the P number).
The M5 worker asks its model for 10 more jobs when its queue is empty (priority 6); the KINETIC bot reviews those for duplicates.

| Job | Title | Ethan priority | Status | Notes |
| --- | --- | --- | --- | --- |
| M5001 | Match state machine | P5 team deathmatch | merged | commit b40abbb |
| M5002 | Match results data model | P5 team deathmatch | merged | commit 1deca37 |
| M5003 | Health and armor component | P5 team deathmatch | merged | commit 0aabca8 |
| M5004 | Floating damage numbers | P4 carbine | merged | commit 5c5569f |
| M5005 | Damage types and resistances | P5 team deathmatch | merged | commit 038fffd |
| M5006 | Weapon stats resource | P4 carbine | merged | commit cdf5782 |
| M5007 | Procedural recoil pattern resource | P4 carbine | merged | commit b3f3389 |
| M5008 | Bullet tracer and impact decals | P4 carbine | failed, needs redo | tracers and decals also exist in c17, review keeps the first one merged |
| M5009 | Camera FOV kick and head bob | P2 movement | merged | commit ed7326b |
| M5010 | Screen shake service | P4 carbine | merged | commit 2275bf0 |
| M5011 | Interaction prompt | infra | failed, needs redo |  |
| M5012 | Config persistence service | infra | merged | commit c6777b5 |
| M5013 | Localization string table | infra | merged | commit 0ec4249 |
| M5014 | Footstep surface lookup | P7 sound | merged | commit afc6c10 |
| M5015 | Rain and wind ambience controller | P7 sound | in progress |  |
| M5016 | Neon light flicker manager | P6 look | merged | commit 759a770 |
| M5017 | Minimap data provider | P5 team deathmatch | merged | commit d6e5457 |
| M5018 | Capture zone objective | P5 team deathmatch | merged | commit 3c33ca1 |
| M5019 | Killcam stub | P5 team deathmatch | merged | commit fe4aa9e |
| M5020 | Scoreboard data model | P5 team deathmatch | merged | commit 6591036 |
| M5021 | Cooldown manager | infra | merged | commit 040d7dc |
| M5022 | Generic node pool | infra | merged | commit f30c18e |
| M5023 | Trigger volume | P3 range | merged | commit 48042cf |
| M5024 | Parkour course checkpoint tracker | P2 movement | done, awaiting review | commit 99bfc2b |
| M5025 | Rain splash particles | P6 look | done, awaiting review | commit 36c6ef2; duplicate of G017; both finished, review keeps the first one merged |
| M5026 | Two bone IK solver | P1 animations | queued | file godot/scripts/systems/two_bone_ik.gd |
| M5027 | Spring damper helpers | P1 animations | queued | file godot/scripts/systems/spring_damper.gd |
| M5028 | Locomotion blend math | P1 animations | queued | file godot/scripts/systems/locomotion_blend.gd |
| M5029 | Footstep phase tracker | P1 animations | queued | file godot/scripts/systems/footstep_phase.gd |
| M5030 | Parkour flow meter | P2 movement | queued | file godot/scripts/systems/flow_meter.gd |
| M5031 | Wall run surface strips | P2 movement | queued | file godot/scripts/world/wallrun_strip_marker.gd |
| M5032 | Range challenge scoring (fastest time) | P3 range | queued | file godot/scripts/systems/range_scoring.gd |
| M5033 | Range challenge definitions | P3 range | queued | file godot/scripts/data/range_challenges.gd |
| M5034 | Weapon profiles data | P4 carbine | queued | file godot/scripts/data/weapon_profiles.gd |
| M5035 | Muzzle flash effect helper | P4 carbine | queued | file godot/scripts/fx/muzzle_flash_fx.gd |
| M5036 | Shell casing ejector | P4 carbine | queued | file godot/scripts/fx/shell_eject.gd |
| M5037 | Killstreak tracker | P5 team deathmatch | queued | file godot/scripts/match/killstreak_tracker.gd |
| M5038 | Bot callsigns | P5 team deathmatch | queued | file godot/scripts/systems/bot_callsigns.gd |
| M5039 | Bot aim model | P5 team deathmatch | queued | file godot/scripts/systems/bot_aim_model.gd |
| M5040 | Cover scoring | P5 team deathmatch | queued | file godot/scripts/systems/cover_scoring.gd |
| M5041 | Bot parkour planner | P5 team deathmatch | queued | file godot/scripts/systems/bot_parkour_planner.gd |
| M5042 | Movement sound effects | P7 sound | queued | file godot/scripts/audio/movement_sfx.gd |
| M5043 | Synth recipes library | P7 sound | queued | file godot/scripts/audio/sfx_recipes.gd |
| M5044 | Hit feedback sounds | P7 sound | queued | file godot/scripts/audio/hit_feedback_sfx.gd |
| M5045 | Reverb zones | P7 sound | queued | file godot/scripts/audio/reverb_zones.gd |
| M5046 | Storm lightning | P6 look | retired Dec 14 (no neon), file deleted by M5818 | file godot/scripts/world/storm_lightning.gd |
| M5047 | Fog mood controller | P6 look | queued | file godot/scripts/world/fog_mood_controller.gd |
| M5048 | Steam vents | P6 look | queued | file godot/scripts/world/steam_vent_fx.gd |
| M5049 | Sweeping searchlights | P6 look | retired Dec 14 (no neon), file deleted by M5818 | file godot/scripts/world/searchlight_sweep.gd |
| M5050 | Feedback capture (F9) | P9 feedback | queued | file godot/scripts/debug/feedback_capture.gd |
| M5051 | Frame stats recorder | P10 frame stats | queued | file godot/scripts/debug/frame_stats.gd |
| M5052 | Performance budget evaluator | P10 frame stats | queued | file godot/scripts/systems/perf_budget.gd |
| M5053 | Playtest bot runner | P11 playtest bot | queued | file godot/scripts/debug/playtest_runner.gd |
| M5054 | Recording hotkeys | P11 playtest bot | queued | file godot/scripts/debug/recording_hotkeys.gd |
| M5055 | Feedback schema | P9 feedback | queued | file godot/scripts/systems/feedback_schema.gd |
| M5101 | Tablet theme helper | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/tablet_theme.gd, queue priority 1 |
| M5102 | Settings store and applier | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/settings_store.gd, queue priority 1 |
| M5103 | Tablet slot card widget | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/slot_card.gd, queue priority 1 |
| M5104 | Tablet page: controls settings | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_settings_controls.gd, queue priority 1 |
| M5105 | Tablet page: leaderboards | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_leaderboards.gd, queue priority 1 |
| M5106 | Tablet page: objectives | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_objectives.gd, queue priority 1 |
| M5107 | Tablet page: scoreboard | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_scoreboard.gd, queue priority 1 |
| M5108 | Tablet page: logs | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_logs.gd, queue priority 1 |
| M5109 | Tablet page: customize placeholder | P8 tablet (Ethan top 2) | queued | file godot/scripts/tablet/page_customize.gd, queue priority 1 |

## Claude Duet, animation queue D21 to D36 (added by the KINETIC bot, Dec 13, 9:55 PM ET)

Run order for Duet: finish D13, then D21 to D28 (Ethan's animation and player model jobs, run these first), then D14 to D20, then D29 to D36.
All new Duet files go under godot/scripts/game/ and tuning in godot/scripts/game/anim_tuning.gd (tests under tests/duet/, docs godot/docs/duet-*.md).
Nobody else is assigned D21 to D28. Keep their status in this table (it is your section too). Specs are in [briefs/duet.md](briefs/duet.md).
Contracts you must follow or answer in questions/: the player anim state dictionary and signals, the soldier_factory group, and body layers 19 and 20 (all in 05-decisions.md, 2026-12-13 entries).

Tags for your existing D13 to D20 rows: D13 P8 tablet stats, D14 P8 tablet map, D15 P1 nanobot assembly, D16 P6 neon signs, D17 P5 range bot waypoints, D18 P5 team score banner, D19 P10 offline leaderboard mock, D20 handoff doc (infra).

| Job | Title | Ethan priority | Status | Notes |
| --- | --- | --- | --- | --- |
| D21 | Code-built low-poly soldier on a humanoid Skeleton3D with team strips | P1 animations | queued, run first (after D13) | Ethan pasted this job; spec in briefs/duet.md |
| D22 | AnimationTree state machine with procedural clips and a loader for optional git-ignored clips | P1 animations | queued, run first (after D13) | Ethan pasted this job; spec in briefs/duet.md |
| D23 | Mirror's Edge style first-person body | P1 animations | queued, run first (after D13) | Ethan pasted this job; spec in briefs/duet.md |
| D24 | Viewmodel arms and carbine animations | P1 animations | queued, run first (after D13) | Ethan pasted this job; spec in briefs/duet.md |
| D25 | Parkour animations (slide, wall run, mantle, vault, land, jump) | P1 animations | queued, run first (after D13) | Ethan pasted this job; spec in briefs/duet.md |
| D26 | Third person for bots and remote players | P1 animations | queued, run first (after D13) | Ethan pasted this job; spec in briefs/duet.md |
| D27 | Anim debug viewer | P1 animations | queued, run first (after D13) | Ethan pasted this job; spec in briefs/duet.md |
| D28 | Headless anim test and KB updates | P1 animations | queued, run first (after D13) | Ethan pasted this job; spec in briefs/duet.md |
| D29 | Hit reactions and death animations | P1 animations | queued | new file godot/scripts/game/anim_reactions.gd |
| D30 | Anim event bus (footsteps, reloads, shells) | P1 animations | queued | new file godot/scripts/game/anim_events.gd |
| D31 | Third person weapon models set | P1 animations | queued | new file godot/scripts/game/weapon_models.gd |
| D32 | Nanobot assembly on the body and weapons | P1 animations | queued | new file godot/scripts/game/body_assembly.gd |
| D33 | Ledge hang and shimmy animations | P2 movement | queued | new file godot/scripts/game/anim_ledge.gd |
| D34 | Animation level of detail for bot crowds | P5 team deathmatch | queued | new file godot/scripts/game/anim_lod.gd |
| D35 | Soldier damage flash, team rim light and death fade | P6 look | queued | new file godot/scripts/game/soldier_team_fx.gd |
| D36 | Killer follow camera on death | P5 team deathmatch | queued | new file godot/scripts/game/spectator_cam.gd |
| D37 | Tablet arm: raised left forearm, wrist socket, raise and lower, sway | P8 tablet (Ethan top 2) | queued | new file godot/scripts/game/tablet_arm.gd; spec in briefs/tablet.md; sent by inbox, run next |
| D38 | Loadout page with four slots, and loadout, stats, map pages at 1280 x 800 | P8 tablet (Ethan top 2) | queued | edit godot/scripts/tablet/page_loadout.gd, page_stats.gd, page_map.gd; spec in briefs/tablet.md |

## Claude Duet (cloud, branch godot-duet)

Duet edits this section. Live status also in `.duet/status.json` on godot-duet.

| Job | Title | Status |
| --- | --- | --- |
| D01 | Team manager | done, awaiting review |
| D02 | Spawn system | done, awaiting review |
| D03 | Team deathmatch mode | done, awaiting review |
| D04 | Range bot | done, awaiting review |
| D05 | Profile store | done, awaiting review |
| D06 | Stats tracker | done, awaiting review |
| D07 | Leaderboard client | done, awaiting review |
| D08 | Ghost replay | done, awaiting review |
| D09 | Ping system | done, awaiting review |
| D10 | Team light rig | done, awaiting review |
| D11 | Duet architecture doc | done, awaiting review |
| D12 | Tablet loadout page | done, awaiting review |
| D13 | Tablet stats page | in progress |
| D14 | Tablet map page | queued |
| D15 | Nanobot assembly effect | queued |
| D16 | Neon sign builder | queued |
| D17 | Range bot waypoint navigation and cover | queued |
| D18 | Team score banner | queued |
| D19 | Offline leaderboard mock | queued |
| D20 | docs/duet-handoff.md | queued |

## Texture sets (P0 visuals, added Dec 13, 10:58 PM ET by the KINETIC bot)

Blender is live on the Gaming PC. Full text: [briefs/textures.md](briefs/textures.md). Output goes only to the git-ignored folder C:\Users\ethan\kinetic-refs\assets\textures\<set>\, never into the repo. Run Blender only through run-blender.ps1.

| Job | Title | Machine | Status |
| --- | --- | --- | --- |
| tx01 | make_texture_set.py: tileable procedural PBR set builder with preview and seam test | Claude Code | queued |
| tx02 | assets\local\textures junction and texture_sets.gd material loader | Claude Code | queued |
| tx03 | Set: gunmetal | Claude Code | queued |
| tx04 | Set: worn_dark_polymer | Claude Code | queued |
| tx05 | Set: concrete | Claude Duet | queued |
| tx06 | Set: white_painted_panels | Claude Duet | queued |
| tx07 | Set: emissive_trim | Claude Duet | queued |
| tx08 | Set: team_red_trim | Gaming PC | queued |
| tx08b | Set: team_blue_trim | Gaming PC | queued |
| tx09 | Site: /models upload endpoint and gallery | KINETIC bot | in progress |
| tx10 | Contact sheet and wire sets into hub materials | Claude Code | queued |
## Unassigned ideas

Anyone may append a line here. The KINETIC bot assigns them.

- Ledge hang and shimmy (design round 4 and 6).
- F3 perf and speedrun telemetry overlay.

## Lore and card answers jobs (added Dec 14, 2026, 12:23 AM ET by a KINETIC helper, appended, nothing else in this file was changed)

Source: Ethan's card answers (story rounds 1 to 8, rounds 22 and 23, tonight's rounds 5 and 6). Everything is in [lore/](lore/README.md). Full brief text for every job is in the lore-*.md files in [briefs/](briefs/README.md). Tonight's answers win over older ones, see [lore/conflicts-and-open-questions.md](lore/conflicts-and-open-questions.md).

Queue priority for all of these is 3: bugs from builds (mfix_, tfix_, F9 feedback, probe and gate failures) stay ahead of everything, then the player model and first person arms (pm01 to pm07, queue priority 1), then the wrist tablet (c50 to c57, D37, D38, queue priority 1 to 2), then these lore jobs, then generic refills. Run order inside a worker: its own section top to bottom unless a Depends on line says otherwise. Rows with HOLD wait for Ethan's answer to question 1 in the conflicts file. Another helper is changing the queue tooling, so these rows are appended only. To mirror them into live queues, load each brief in order from the lore-*.md file named in the Notes column.

Ethan priority tags used here: P0 visuals, P1 animations, P2 movement, P4 carbine, P5 team deathmatch, P6 look, P7 sound, P8 tablet or build info, P10 frame stats, P11 playtest or docs, each tagged (lore).

### Gaming PC (Strata, models only) (34 jobs)

| Job | Title | Ethan priority | Status | Notes |
| --- | --- | --- | --- | --- |
| sm101_corridor_wall_panel | Corridor wall panel, 3 variants | P0 visuals (lore, map 01) | dropped (duplicate, merged into sm050, Dec 14 12:45 AM ET) | file godot/tools/blender/models/corridor_wall_panel.py; brief: briefs/lore-strata-models.md |
| sm102_corridor_blast_door | Blast door and frame, open and closed | P0 visuals (lore, map 01) | dropped (duplicate, merged into sm056, Dec 14 12:45 AM ET) | file godot/tools/blender/models/corridor_blast_door.py; brief: briefs/lore-strata-models.md |
| sm103_corridor_ceiling_light | Caged ceiling light fixture, working and broken | P0 visuals (lore, map 01) | dropped (duplicate, merged into sm054, Dec 14 12:45 AM ET) | file godot/tools/blender/models/corridor_ceiling_light.py; brief: briefs/lore-strata-models.md |
| sm104_wall_breach_section | Wall section with a blast breach | P2 movement (lore, map 01) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/wall_breach_section.py; brief: briefs/lore-strata-models.md |
| sm105_skylight_bay | Skylight bay for overcast daylight | P0 visuals (lore, map 01) | dropped (duplicate, merged into sm055, Dec 14 12:45 AM ET) | file godot/tools/blender/models/skylight_bay.py; brief: briefs/lore-strata-models.md |
| sm106_vault_cover_low | Low vault cover, 1.0 m | P2 movement (lore, map 01) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/vault_cover_low.py; brief: briefs/lore-strata-models.md |
| sm107_mantle_ledge_block | Mantle ledge block, 1.8 m | P2 movement (lore, map 01) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/mantle_ledge_block.py; brief: briefs/lore-strata-models.md |
| sm108_wallrun_lane_panel | Wall run lane panel | P2 movement (lore, map 01) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/wallrun_lane_panel.py; brief: briefs/lore-strata-models.md |
| sm109_wallclimb_surface | Climbable wall surface (wall climb) | P2 movement (lore, map 01) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/wallclimb_surface.py; brief: briefs/lore-strata-models.md |
| sm120_kestrel_camp_bay_piece | Kestrel camp: motor pool bay piece | P0 visuals (lore, hub) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/kestrel_camp_bay.py; brief: briefs/lore-strata-models.md |
| sm121_bastion_camp_wall_segment | Bastion camp: wall and watch post piece | P0 visuals (lore, hub) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/bastion_camp_wall.py; brief: briefs/lore-strata-models.md |
| sm130_set_scorched_concrete | Texture set: scorched concrete | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/sets/scorched_concrete_set.py; brief: briefs/lore-strata-models.md; after tx01 (make_texture_set.py) merged, otherwise standalone bake |
| sm131_set_peeling_painted_steel | Texture set: peeling painted steel | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/sets/peeling_painted_steel_set.py; brief: briefs/lore-strata-models.md; after tx01 |
| sm132_decal_scorch_atlas | Decal atlas: scorch and blast marks | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/decals/scorch_atlas.py; brief: briefs/lore-strata-models.md |
| sm133_decal_stencil_atlas | Decal atlas: facility stencil text | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/decals/stencil_atlas.py; brief: briefs/lore-strata-models.md |
| sm134_decal_nfr_insignia | Decals: NFR insignia and overpaints | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/decals/nfr_insignia.py; brief: briefs/lore-strata-models.md |
| sm135_decal_propaganda_posters | Decals: corp propaganda posters | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/decals/propaganda_posters.py; brief: briefs/lore-strata-models.md |
| sm136_decal_grime_and_marks | Decal atlas: bullet pits, grime, tally marks | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/decals/grime_marks_atlas.py; brief: briefs/lore-strata-models.md |
| sm110_assembly_cradle | Recruit assembly cradle | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/assembly_cradle.py; brief: briefs/lore-environment-props.md |
| sm111_assembly_bay_sign | Hanging 'Recruit Assembly Bay' sign housing | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/assembly_bay_sign.py; brief: briefs/lore-environment-props.md |
| sm112_sealed_foundry_hatch | Sealed foundry hatch (Season 0 finale prop) | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/sealed_foundry_hatch.py; brief: briefs/lore-environment-props.md |
| sm113_facility_screen_wall | Wall mounted facility screen | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/facility_screen_wall.py; brief: briefs/lore-environment-props.md |
| sm114_pa_speaker_grille | PA speaker (ARGUS voice source) | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/pa_speaker.py; brief: briefs/lore-environment-props.md |
| sm115_argus_terminal | ARGUS terminal | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/argus_terminal.py; brief: briefs/lore-environment-props.md |
| sm116_training_drone | Training drone | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/training_drone.py; brief: briefs/lore-environment-props.md |
| sm117_kestrel_barricade | Kestrel barricade set | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/kestrel_barricade.py; brief: briefs/lore-environment-props.md |
| sm118_bastion_shield_barrier | Bastion shield barrier | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/bastion_shield_barrier.py; brief: briefs/lore-environment-props.md |
| sm119_sato_stall | Sato's stall (hero prop) | P0 visuals (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/sato_stall.py; brief: briefs/lore-environment-props.md |
| sm140_sato_cyber_arm | Sato cybernetic arm module | P1 animations (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/sato_cyber_arm.py; brief: briefs/lore-characters-factions.md; after pm01 base body merged, pm02 rig for bone names |
| sm141_sato_face_plate | Sato half face plate and eye module | P1 animations (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/sato_face_plate.py; brief: briefs/lore-characters-factions.md; after pm01 |
| sm142_renner_scar_decal | Renner scar decal set | P1 animations (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/decals/renner_scars.py; brief: briefs/lore-characters-factions.md |
| sm143_remnant_patch_set | Remnant patches and insignia pieces | P1 animations (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/remnant_patches.py; brief: briefs/lore-characters-factions.md |
| sm144_remnant_mismatched_plates | Remnant mismatched armor plates | P1 animations (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/remnant_plates.py; brief: briefs/lore-characters-factions.md; after pm03 gear script merged for socket names |
| sm145_corp_patches | Kestrel and Bastion shoulder patches | P1 animations (lore) | loaded (Strata briefs, Dec 14 12:45 AM ET) | file godot/tools/blender/models/corp_patches.py; brief: briefs/lore-characters-factions.md |

### Astra and Claude Code (heavy lane) (20 jobs)

| Job | Title | Ethan priority | Status | Notes |
| --- | --- | --- | --- | --- |
| c110_pm08_kestrel_gear | Kestrel gear variant for the soldier | P1 animations (lore) | loaded (Astra queue, Dec 14 12:45 AM ET) | file godot/tools/blender/make_gear_kestrel.py; brief: briefs/lore-characters-factions.md; after pm03 make_player_gear.py merged |
| c111_pm09_bastion_gear | Bastion gear variant for the soldier | P1 animations (lore) | loaded (Astra queue, Dec 14 12:45 AM ET) | file godot/tools/blender/make_gear_bastion.py; brief: briefs/lore-characters-factions.md; after pm03 |
| c112_pm10_remnant_gear | Remnant gear set (white, worn, patched) | P1 animations (lore) | loaded (Astra queue, Dec 14 12:45 AM ET) | file godot/tools/blender/make_gear_remnant.py; brief: briefs/lore-characters-factions.md; after pm03, sm143, sm144 if present |
| c113_pm11_npc_renner | NPC: Commander Dax Renner | P1 animations (lore) | loaded (Astra queue, Dec 14 12:45 AM ET) | file godot/tools/blender/make_npc_renner.py; brief: briefs/lore-characters-factions.md; after c110, sm142 |
| c114_pm12_npc_crane | NPC: Commander Elias Crane | P1 animations (lore) | loaded (Astra queue, Dec 14 12:45 AM ET) | file godot/tools/blender/make_npc_crane.py; brief: briefs/lore-characters-factions.md; after c111 |
| c115_pm13_npc_sato | NPC: Sato, the arms dealer | P1 animations (lore) | loaded (Astra queue, Dec 14 12:45 AM ET) | file godot/tools/blender/make_npc_sato.py; brief: briefs/lore-characters-factions.md; after pm01, sm140, sm141 |
| c120_move_titanfall_pace | Titanfall pace retune of base movement | P2 movement (lore) | dropped (duplicate, merged into tune01, Dec 14 12:45 AM ET) | file godot/scripts/tuning.gd; brief: briefs/lore-movement-gunplay.md |
| c121_move_momentum_chain | Momentum chain: speed carries and builds across moves | P2 movement (lore) | dropped (duplicate, merged into tune02, Dec 14 12:45 AM ET) | file godot/scripts/player/abilities/momentum_chain.gd; brief: briefs/lore-movement-gunplay.md; after c120 |
| c122_move_wall_climb | Wall climb ability | P2 movement (lore) | dropped (duplicate, merged into tune04, Dec 14 12:45 AM ET) | file godot/scripts/player/abilities/wallclimb.gd; brief: briefs/lore-movement-gunplay.md; after c120 |
| c123_move_shoot_rules | Shooting allowed during moves except climbs and mantles | P4 carbine (lore) | loaded (Astra queue, Dec 14 12:45 AM ET) | file godot/scripts/weapons/gun.gd; brief: briefs/lore-movement-gunplay.md; after c122 |
| c124_move_fall_damage | Fall damage only on huge drops | P2 movement (lore) | dropped (duplicate, merged into tune06, Dec 14 12:45 AM ET) | file godot/scripts/player/player.gd; brief: briefs/lore-movement-gunplay.md; after c120 |
| c125_gun_recoil_ttk | Light arcade recoil and medium TTK retune | P4 carbine (lore) | dropped (duplicate, merged into tune05 and tune06, Dec 14 12:45 AM ET) | file godot/scripts/tuning.gd; brief: briefs/lore-movement-gunplay.md; after c120 |
| c126_playtest_move_chain | Playtest route for the movement chain | P11 playtest bot (lore) | dropped (duplicate, merged into pt01, Dec 14 12:45 AM ET) | file godot/tests/routes/movement_chain_route.json; brief: briefs/lore-movement-gunplay.md; after c121, c122 |
| c127_look_overcast_preset | World look preset: overcast daytime, indoor facility | P0 visuals (lore, map 01) | loaded (Astra queue, Dec 14 12:45 AM ET) | file godot/scripts/visual/world_look_overcast.gd; brief: briefs/lore-maps.md |
| c128_team_side_lighting | Team side lighting: each team's side lit in its colour | P0 visuals (lore, map 01) | dropped (duplicate, merged into map02, Dec 14 12:45 AM ET) | file godot/scripts/visual/team_side_lights.gd; brief: briefs/lore-maps.md |
| c129_scoreboard_tablet_only | Scoreboard lives only in the wrist tablet | P8 tablet (lore) | dropped (duplicate, merged into hud01, Dec 14 12:45 AM ET) | file godot/scripts/ui/scoreboard_policy.gd; brief: briefs/lore-environment-props.md |
| c130_lore_wiring_a | Wire lore data into the tablet and loading screen | P8 tablet (lore) | loaded (Astra queue, Dec 14 12:45 AM ET) | file godot/scripts/main.gd; brief: briefs/lore-environment-props.md; after M5401 to M5409, G401, D51, D52 |
| c131_lore_wiring_b | Wire ARGUS announcer, glitch event and facility screens | P5 team deathmatch (lore) | loaded (Astra queue, Dec 14 12:45 AM ET) | file godot/scripts/main.gd; brief: briefs/lore-environment-props.md; after M5411, M5412, G403, G404, G410 |
| c132_map01_builder | Map 01 greybox builder from the layout data | P5 team deathmatch (lore, map 01) | dropped (duplicate, merged into map01, Dec 14 12:45 AM ET) | file godot/scripts/maps/map01_builder.gd; brief: briefs/lore-maps.md; after M5415 layout data |
| c133_rooftop_yard_builder | Rooftop Yard greybox builder (after Ethan confirms map order) | P5 team deathmatch (lore) | HOLD (not loaded, waits on Ethan's map order answer) | file godot/scripts/maps/rooftop_yard_builder.gd; brief: briefs/lore-maps.md; after M5416 layout data and Ethan's answer to question 1 |

### M5 Pro (23 jobs)

| Job | Title | Ethan priority | Status | Notes |
| --- | --- | --- | --- | --- |
| M5401_lore_argus_lines | ARGUS lines data | P7 sound (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/lore/argus_lines.gd; brief: briefs/lore-copy-text.md |
| M5402_lore_logs_kestrel | Kestrel tablet logs data | P8 tablet (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/lore/logs_kestrel.gd; brief: briefs/lore-copy-text.md |
| M5403_lore_logs_bastion | Bastion tablet logs data | P8 tablet (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/lore/logs_bastion.gd; brief: briefs/lore-copy-text.md |
| M5404_lore_logs_nfr | NFR archive logs data | P8 tablet (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/lore/logs_nfr.gd; brief: briefs/lore-copy-text.md |
| M5405_lore_loading_text | Loading screen text data | P8 build info (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/lore/loading_text.gd; brief: briefs/lore-copy-text.md |
| M5406_lore_hub_signage | Hub signage text data | P6 look (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/lore/hub_signage.gd; brief: briefs/lore-copy-text.md |
| M5407_lore_facility_screens | Facility screen text data | P6 look (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/lore/facility_screens.gd; brief: briefs/lore-copy-text.md |
| M5408_lore_prop_text | Environment prop text data | P6 look (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/lore/prop_text.gd; brief: briefs/lore-environment-props.md |
| M5409_lore_codex | Lore codex data (glossary and public character entries) | P8 tablet (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/lore/lore_codex.gd; brief: briefs/lore-copy-text.md |
| M5410_lore_corp_data | Corp data: names, colours, slogans, commanders | P6 look (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/lore/corp_data.gd; brief: briefs/lore-characters-factions.md |
| M5411_argus_announcer | ARGUS announcer: event to line selector | P7 sound (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/systems/argus_announcer.gd; brief: briefs/lore-copy-text.md; after M5401 |
| M5412_argus_glitch_event | Season 0 ARGUS glitch event scheduler | P5 team deathmatch (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/systems/argus_glitch_event.gd; brief: briefs/lore-copy-text.md; after M5401 |
| M5413_move_targets_data | Movement targets data (Titanfall pace) | P2 movement (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/movement_targets.gd; brief: briefs/lore-movement-gunplay.md |
| M5414_gunplay_ttk_math | TTK math helper | P4 carbine (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/systems/ttk_math.gd; brief: briefs/lore-movement-gunplay.md |
| M5415_map01_layout_data | Map 01 layout data | P5 team deathmatch (lore, map 01) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/maps/map01_layout.gd; brief: briefs/lore-maps.md |
| M5416_rooftop_yard_layout_data | Rooftop Yard layout data (low priority) | P5 team deathmatch (lore) | HOLD (not loaded, waits on Ethan's map order answer) | file godot/scripts/data/maps/rooftop_yard_layout.gd; brief: briefs/lore-maps.md |
| M5417_team_side_light_config | Team side light config data | P0 visuals (lore, map 01) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/scripts/data/team_side_light_config.gd; brief: briefs/lore-maps.md |
| M5418_perf_target_240 | Perf budget target for 240 fps on the 5080 | P10 frame stats (lore) | dropped (duplicate, merged into pt03, Dec 14 12:45 AM ET) | file godot/scripts/data/perf_targets.gd; brief: briefs/lore-movement-gunplay.md |
| M5419_test_lore_data | Unit test: lore data files | P11 docs (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/tests/unit/test_lore_data.gd; brief: briefs/lore-copy-text.md; after M5401 to M5410 |
| M5420_test_argus_announcer | Unit test: ARGUS announcer rules | P11 docs (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/tests/unit/test_argus_announcer.gd; brief: briefs/lore-copy-text.md; after M5411 |
| M5421_test_lore_spoiler_guard | Unit test: Season 0 spoiler guard and em dash guard | P11 docs (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/tests/unit/test_lore_spoiler_guard.gd; brief: briefs/lore-copy-text.md; after M5401 to M5409 |
| M5422_test_movement_targets | Unit test: movement targets and TTK math | P2 movement (lore) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/tests/unit/test_movement_targets.gd; brief: briefs/lore-movement-gunplay.md; after M5413, M5414 |
| M5423_test_map_layout_data | Unit test: map layout data | P11 docs (lore, map 01) | loaded (M5 queue, Dec 14 12:45 AM ET) | file godot/tests/unit/test_map_layout_data.gd; brief: briefs/lore-maps.md; after M5415 |

### M1 Pro (12 jobs)

| Job | Title | Ethan priority | Status | Notes |
| --- | --- | --- | --- | --- |
| G401_loading_lore_label | Loading screen lore label | P8 build info (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/ui/loading_lore_label.gd; brief: briefs/lore-copy-text.md; after M5405 |
| G402_hub_signage_label3d | Hub signage Label3D helper | P6 look (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/hub/hub_signage_label.gd; brief: briefs/lore-environment-props.md; after M5406 |
| G403_facility_screen_node | Facility screen node (scoreboard and propaganda) | P6 look (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/hub/facility_screen.gd; brief: briefs/lore-environment-props.md; after M5407 |
| G404_pa_announcement_player | PA announcement player | P7 sound (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/audio/pa_player.gd; brief: briefs/lore-copy-text.md; after M5401, M5411 |
| G405_argus_waveform_widget | ARGUS audio waveform widget | P8 tablet (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/ui/argus_waveform.gd; brief: briefs/lore-copy-text.md |
| G406_codex_entry_card | Codex entry card widget | P8 tablet (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/tablet/codex_entry_card.gd; brief: briefs/lore-copy-text.md |
| G407_stencil_decal_label | Stencil text decal node | P6 look (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/hub/stencil_decal.gd; brief: briefs/lore-environment-props.md |
| G408_assembly_bay_sign | Assembly bay sign node | P6 look (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/hub/assembly_bay_sign.gd; brief: briefs/lore-environment-props.md; after M5408 |
| G409_name_plate_scratched | Scratched name plate node | P6 look (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/hub/name_plate_scratched.gd; brief: briefs/lore-environment-props.md; after M5408 |
| G410_glitch_overlay_fx | Glitch overlay effect | P5 team deathmatch (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/fx/glitch_overlay.gd; brief: briefs/lore-copy-text.md |
| G411_log_row_widget | Tablet log row widget | P8 tablet (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/tablet/log_row.gd; brief: briefs/lore-copy-text.md |
| G412_poster_wall | Poster wall node | P6 look (lore) | loaded (M1 queue, Dec 14 12:45 AM ET) | file godot/scripts/hub/poster_wall.gd; brief: briefs/lore-environment-props.md |

### Claude Duet (6 jobs)

| Job | Title | Ethan priority | Status | Notes |
| --- | --- | --- | --- | --- |
| D51_tablet_logs_collections | Tablet logs page with three collections | P8 tablet (lore) | sent (Duet inbox, Dec 14 12:45 AM ET) | file godot/scripts/tablet/page_logs.gd; brief: briefs/lore-copy-text.md; after M5108 page_logs merged, M5402 to M5404, G411 |
| D52_tablet_codex_page | Tablet codex page | P8 tablet (lore) | sent (Duet inbox, Dec 14 12:45 AM ET) | file godot/scripts/tablet/page_codex.gd; brief: briefs/lore-copy-text.md; after M5409, G406 |
| D53_tablet_corp_select | Tablet corp select page (sign with Kestrel or Bastion) | P8 tablet (lore) | sent (Duet inbox, Dec 14 12:45 AM ET) | file godot/scripts/tablet/page_corp_select.gd; brief: briefs/lore-characters-factions.md; after M5410, D05 profile_store |
| D54_tablet_argus_strip | ARGUS waveform strip on the tablet header | P8 tablet (lore) | sent (Duet inbox, Dec 14 12:45 AM ET) | file godot/scripts/tablet/argus_strip.gd; brief: briefs/lore-copy-text.md; after G405 |
| D55_hub_camp_dressing | Hub camp variant by corp | P6 look (lore) | sent (Duet inbox, Dec 14 12:45 AM ET) | file godot/scripts/game/hub_camp_variant.gd; brief: briefs/lore-environment-props.md; after M5406, M5410 |
| D56_npc_hub_idle | Hub NPC idle behaviour (Sato at the stall) | P1 animations (lore) | sent (Duet inbox, Dec 14 12:45 AM ET) | file godot/scripts/game/npc_idle.gd; brief: briefs/lore-environment-props.md; after c115 npc_sato.glb optional |

Totals: 95 jobs (Gaming PC (Strata, models only) 34, Astra and Claude Code (heavy lane) 20, M5 Pro 23, M1 Pro 12, Claude Duet 6).

### Overlap check against the Round 5 and 6 jobs (tune01 to tune06, map01 to map03, fx01 to fx04, hud01, pt01 to pt03, sm050 to sm057)

Another helper queued those jobs at about the same time (recorded in 05-decisions.md, "Round 5 and 6 decisions"). Their briefs are not in this folder yet, so overlap is judged by title. Rule, same as the board header: before starting, search the board and the worker queue for the file path. Whichever job landed first wins, the later one is marked dropped (duplicate of <id>) and its Depends on rows are re-pointed. The numbers in [briefs/lore-movement-gunplay.md](briefs/lore-movement-gunplay.md) are the shared source for tune01 to tune06 (they have no numbers of their own that this doc contradicts).

| Lore job | Likely overlaps | What to do |
| --- | --- | --- |
| c120_move_titanfall_pace, c125_gun_recoil_ttk | tune01 to tune06 (movement_tuning.gd, gun_tuning.gd, combat_tuning.gd) | If tune jobs already set pace, recoil and TTK, drop c120 and c125 as duplicates and make the tune jobs read the targets table. |
| c121_move_momentum_chain, c122_move_wall_climb, c123_move_shoot_rules, c124_move_fall_damage | tune jobs only if they add the abilities, otherwise unique | Keep unless a tune job already creates the same file. |
| c126_playtest_move_chain | pt01, pt02 (playtest_mode.gd, test course) | Keep only the chain speed assertion as an addition to pt01 or pt02, otherwise drop. |
| c127_look_overcast_preset, c128_team_side_lighting, c132_map01_builder, M5415_map01_layout_data | map01 to map03, fx01 to fx04 | Compare files. The layout numbers in briefs/lore-maps.md (spawns west and east, 12 vault covers, 8 wall run lanes) should win if map01 has none. |
| sm101_corridor_wall_panel, sm102_corridor_blast_door, sm103_corridor_ceiling_light, sm105_skylight_bay | sm050 to sm057 (scorched panel, ceiling light strip, skylight frame, damaged door frame, and others) | The sm05x jobs win. Drop the matching sm10x row as a duplicate if the same asset exists; keep the variants and dimensions in the sm10x brief as notes. |
| sm104, sm106, sm107, sm108, sm109 | none (breach, vault cover, mantle block, wall run lane, climb surface) | Keep. |
| M5418_perf_target_240 | pt03, fx04 (perf budget slices, 240 fps) | Drop if pt03 already stores the targets. |
### Overlap result and live load (KINETIC bot, Dec 14 12:45 AM ET)

Applied the table above against the round 5 and 6 jobs. Dropped as duplicates and merged into the surviving brief (the lore brief text is appended to it in the live queue): c120 into tune01, c121 into tune02, c122 into tune04 (tune04 creates wallclimb.gd if missing), c124 into tune06, c125 into tune05 and tune06, c126 into pt01 (chain speed assertion), c128 into map02, c129 into hud01, c132 into map01 (lore-maps.md layout numbers win, read from M5415), M5418 into pt03 (pt03 writes perf_targets.gd), sm101 into sm050, sm102 into sm056, sm103 into sm054, sm105 into sm055 (variants and dimensions kept as notes). Kept: c123 (now after tune04), c127, M5413 to M5415, M5417, sm104, sm106 to sm109. Held, not loaded: c133 and M5416 (M5416 sits in the M5 queue with status hold, c133 brief in hub-logs/godot/briefs/held). Live load: Strata 30 model, texture and decal briefs, Astra 10 jobs (inserted after the tune and tablet jobs, before fx01), M5 21, M1 12 (all pass the godot/scripts/*.gd path rule), Duet 6 by inbox. Texture sets and decal atlases (sm130 to sm136, sm142) keep their sets/ and decals/ paths; the model runner now builds those folders too and accepts PNG output for them.


## Photoreal 4K and no neon jobs (KINETIC bot, Dec 14 2026, 7:55 AM ET)

Spec: [specs/render-photoreal-4k.md](specs/render-photoreal-4k.md). Authorized by Ethan: "I meant moreso the 4k realistic graphics" (7:27 AM), "Drop the whole neon stuff" and "Just make it a grim place like blade runner" (7:31 AM), "I feel like I can barely see anything" (dev.545). Bugs, the player model, FP arms and the tablet stay first, except the QUICK brightness and neon removal jobs Ethan flagged (queue priority 0, front of the Mac queues). Mac job files live in each Mac queue folder (~/kinetic-m5-worker/queue and ~/kinetic-godot-queue); PC briefs in hub-logs/godot/briefs.

| ID | Logical | Title | Worker | Queue priority | Status |
| --- | --- | --- | --- | --- | --- |
| M5801 | vis01 | QUICK: grim_day_look.gd (overcast sky and sun, exposure 1.6, ambient sky fill, SDFGI plus SSIL bounce, light haze, clears skyline and rain) | M5 Pro | 0 (front) | queued |
| G801 | vis02a | QUICK: hub_builder.gd overcast sky and sun, no rain, red and blue strips only, brighter floor and walls | M1 Pro | 0 (front) | queued |
| G802 | vis02b | QUICK: lighting_pass.gd and tuning LIGHT_ consts: no magenta or cyan strips, no rain boost, grey fog and ambient, no black mirror floor | M1 Pro | 0 (front) | queued |
| G803 | vis02c | QUICK: remove skyline_backdrop from main.gd PARTS and ready_room.gd | M1 Pro | 0 (front) | queued |
| G804 | vis01b | QUICK: weapon_material.gd readable gun (no black placeholder) | M1 Pro | 0 (front) | queued |
| M5802 | vis02d | QUICK: hub_dressing.gd and neon_signs.gd no neon signs | M5 Pro | 0 (front) | queued |
| M5810 | rp01 | Render preset data table (max4k, competitive) | M5 Pro | 2 | queued |
| M5811 | rp02 | Render preset applier | M5 Pro | 2 | queued, after M5810 |
| G810 | rp03 | Tablet Graphics page render preset toggle | M1 Pro | 2 | queued, after M5811 |
| M5817 | rp15 | look_audit.gd (scene census, luminance, no neon check) | M5 Pro | 2 | queued |
| M5818 | rp14 | Retire neon, rain, storm and searchlight scripts and tests | M5 Pro | 2 | queued |
| c127 | rp04 | world_look.gd single owner of environment, sun, camera attributes (merged with c92) | Astra, Claude when back | 2 | merged brief, queued |
| c91 | rp01b | project.godot Max Quality defaults (merged with the spec numbers) | Astra, Claude when back | 2 | merged brief, queued |
| M5812 | rp05 | Color grading LUT builder | M5 Pro | 3 | queued |
| M5813 | rp06 | Wet surface shader | M5 Pro | 3 | queued |
| G811 | rp07 | Grime and wear decal set placer | M1 Pro | 3 | queued |
| M5814 | rp08 | PBR material upgrade pass (4K sets, detail normals) | M5 Pro | 3 | queued, needs the Strata sets |
| M5815 | rp10 | Per preset perf budgets | M5 Pro | 3 | queued |
| M5816 | rp11 | Light budget part | M5 Pro | 3 | queued |
| G812 | rp12 | Lens FX: chromatic aberration off, grain, vignette, ADS depth of field | M1 Pro | 3 | queued |
| G813 | rp13 | Probe --render-preset argument | M1 Pro | 3 | queued |
| sm150 | rp08a | Strata: board-formed concrete hero set 4096 | Strata | 3 | queued |
| sm151 | rp08b | Strata: stained corroded steel set 4096 | Strata | 3 | queued |
| sm152 | rp08c | Strata: rubber grip hero set 4096 | Strata | 3 | queued |
| sm153 | rp08d | Strata: detail normal pack 1024 | Strata | 3 | queued |
| sm154 | rp06b | Strata: wetness, grime and edge wear mask maps | Strata | 3 | queued |
| sm155 | rp08e | Strata: facility floor concrete dry plus puddle 2048 | Strata | 3 | queued |
| sm156 | rp07a | Strata: water stain decal atlas | Strata | 3 | queued |
| sm157 | rp07b | Strata: rust and corrosion decal atlas | Strata | 3 | queued |
| sm160 | rp09a | Strata: carbine hero pass 35k | Strata | 3 | queued |
| sm161 | rp09b | Strata: sidearm hero pass 20k | Strata | 3 | queued |
| sm162 | rp09c | Strata: SMG hero model 35k | Strata | 3 | queued |
| sm163 | rp09d | Strata: combat knife hero pass 12k | Strata | 3 | queued |
| sm164 | rp09e | Strata: impulse grenade hero pass 6k | Strata | 3 | queued |
| sm165 | rp09f | Strata: armory cage hero 15k | Strata | 3 | queued |
| sm166 | rp09g | Strata: workbench hero 12k | Strata | 3 | queued |
| sm167 | rp09h | Strata: blast door hero 20k | Strata | 3 | queued |
| sm168 | rp09i | Strata: caged work light (practical fixture) 3k | Strata | 3 | queued |

### Dedupe and cancellations (Dec 14, 7:55 AM ET)

- c91_v02_render_settings and c127_look_overcast_preset: brief rewritten in place with the spec numbers (merged, no new job). c127 also absorbs c92_v03_world_look.
- c92_v03_world_look and c93_v04_hub_materials: cancelled (c92 and c93 were already fed to Duet as inbox M29 and M27, the cancel is Duet inbox M33). c39_skyline_backdrop (skyline) cancelled; M5046 storm lightning and M5049 searchlights retired.
- fx01 (fog), fx02 (reflections), fx03 (bloom), fx04 (240 fps pass): briefs extended with a SPEC UPDATE paragraph, no new jobs. fx04 owns the Competitive preset numbers.
- tx03 gunmetal and tx04 worn polymer: bake at 4096 (appended). sm014 hanging lamp, sm054 ceiling light strip, sm029 warning lamp: appended colour rules (practical white or dull amber only).
- M5202 wet_surface_material.gd, G204 puddle_decals.gd and c98 quality_presets.gd stay and are extended by M5813, G811 and M5810 to M5811.
- Not duplicated: the existing weapon models sm001 (carbine, 12k), sm004 (knife), sm005 (sidearm) stay for the LOD and low spec path; the hero files are new names.

## Dec 14, 7:49 AM ET: tablet team color and Rooftop Yard megastructures (priority 1, after the priority 0 quick jobs)

Not routed to Claude (limited until 11:30 AM) or Astra (runs timing out). M5 only takes new files (its worker skips files that already exist on another branch), so edits went to M1 and Duet.

| Job | Worker | Priority | File | Status |
|---|---|---|---|---|
| G820 tablet_theme accent follows team | M1 | 1 | godot/scripts/tablet/tablet_theme.gd | open |
| M5821 tablet_team_tint.gd | M5 | 1 | godot/scripts/tablet/tablet_team_tint.gd | open |
| D57 tablet pages and device use the team accent | Duet (inbox M81) | next job | godot/scripts/tablet/page_*.gd, tablet device | open |
| M5822 megastructure_skyline.gd | M5 | 1 | godot/scripts/world/megastructure_skyline.gd | open |
| G821 megastructure skyline test | M1 | 1 | godot/tests/unit/test_megastructure_skyline.gd | open |
| D58 wire megastructures into Rooftop Yard and a probe shot | Duet (inbox M81) | after D57 | rooftop yard builder or probe | open |

## Dec 14, 7:58 AM ET: stuck priority 0 look jobs re-queued (M5 skips existing files)

M5 copies cancelled: M5802, M5820, M5823, M5818. Nothing routed to Claude (limited until 11:30 AM) or Astra (timing out). All run ahead of G820, G821 and the other priority 1 jobs.

| Job | Worker | Priority | File | Was |
|---|---|---|---|---|
| G822 hub_dressing.gd drop neon sign placements | M1 | 0 | godot/scripts/hub/hub_dressing.gd | M5802 |
| G823 neon_signs.gd red and blue only, no auto build | M1 | 0 | godot/scripts/hub/neon_signs.gd | M5802 |
| G824 tuning.gd LIGHT_ consts | M1 | 0 | godot/scripts/tuning.gd | M5823 (G802) |
| D59 hub_builder.gd overcast look | Duet (inbox M123) | now | godot/scripts/hub/hub_builder.gd | M5820 (G801) |
| D60 lighting_pass.gd no neon or rain | Duet (inbox M123) | now | godot/scripts/hub/lighting_pass.gd | M5823 (G802) |
| D61 retire neon, rain, storm, searchlight scripts | Duet (inbox M123) | after D60 | several files | M5818 |

## Dec 14, 8:10 AM ET: new PC edit lane for existing files (priority 0 look fixes)

New lane: the PC edit runner (C:\Users\ethan\kinetic-refs\hub-logs\pcedit, local Ollama gpt-oss:20b on the RTX 5080, hidden, below normal priority, pauses while blender.exe runs or gaming.flag exists). One job edits one existing file with SEARCH/REPLACE blocks, passes the PC pre-commit gate (headless --check-only plus neon lint) and is pushed to godot-pcedit; the merge lane now also merges godot-pcedit. Reason: M5 skips existing files, M1 failed every edit, Strata is down, Duet has not committed since 12:13 AM ET (Claude based), Claude and Astra are limited.

| Job | File | Priority | Replaces |
|---|---|---|---|
| PC001 | godot/scripts/hub/hub_dressing.gd | 0 | G822, M5802 |
| PC002 | godot/scripts/hub/neon_signs.gd | 0 | G823, M5802 |
| PC003 | godot/scripts/hub/hub_builder.gd | 0 | D59, G801, M5820 |
| PC004 | godot/scripts/hub/lighting_pass.gd | 0 | D60, G802, M5823 |
| PC005 | godot/scripts/main.gd (skyline PARTS line) | 0 | G803 part 1 |
| PC006 | godot/scripts/flow/ready_room.gd (skyline) | 0 | G803 part 2 |
| PC007 | godot/scripts/visual/weapon_material.gd | 0 | G804, M5824 |
| PC008 | godot/scripts/tablet/tablet_theme.gd | 1 | G820, M5825 |

G824 (tuning.gd LIGHT_ consts) finished on M1 and waits for the merge gate. Cancelled duplicates: G822, G823, G820 on M1; D59, D60 for Duet (inbox M155). Reroute fix: reroute.ps1 no longer treats Duet as alive unless godot-duet has a commit in the last 3 hours (the 07:44 to 07:58 run had dumped about 100 Astra jobs into Duet's inbox); held jobs now stay in their queue.


## Dec 14, 10:50 AM ET: look follow-ups after dev.609 (KINETIC Art, priority 1)

Briefs in briefs/a01 to a04. The KINETIC Pipeline bot queues them; split into the one-file steps named in each brief for the PC edit lane. None touch anim_controller.gd.

| Job | Lane | Priority | Files | Status |
|---|---|---|---|---|
| a01 tablet team wiring (TabletTheme.set_team callers, ready room and match, probe shots) | PC edit (a01a to a01f) or Claude | 1 | tablet_theme.gd, tablet_ui.gd, new tablet_team_tint.gd, tablet_ingame.gd, ready_room.gd, probe_mode.gd | open, supersedes M5821 |
| a02 team color sets A and B side by side in the ready room | Claude or PC edit (a02a to a02c) | 1 | new debug/team_color_compare.gd, tuning.gd, ready_room.gd, probe_mode.gd | open, after a01e and a01f on shared files |
| a03 medium battle wear and dull amber climb edge paint (CC0 only) | Claude plus Gaming PC downloads | 2 | new visual/battle_wear.gd, new visual/climb_edge_paint.gd, tuning.gd, MANIFEST.txt, CREDITS.md | open |
| a04 team light fixtures and course sign recolor | PC edit (a04a to a04d) or Claude | 1 | new visual/team_light_fixtures.gd, lighting_pass.gd, parkour_course.gd, hub_ziplines.gd | open |

Already done, not repeated: PC008 (as PC026 and PC027, merged to godot-port 10:17 AM ET) added TabletTheme.set_team; it has no caller yet, which is what a01 fixes. D57 (pages use the accent) stays open and separate.


## Dec 14, 12:50 PM ET: art in the build (KINETIC Art, priority 0 after Ethan's 12:24 PM verdict)

Briefs in briefs/i00 to i07 (index in briefs/README.md). Player visible work only; tool and tuner jobs are cut. Lane per step is in each brief (PC edit lane steps are one edit each; Claude for new files and Blender sessions). Statuses are open until Pipeline queues them.

| Job | Lane | Order | Files | Status |
| --- | --- | --- | --- | --- |
| i00a merge godot-duet into godot-port | Pipeline | 1 | none (merge) | open, clean per merge-tree |
| i00c shot harness, baseline shots | PC edit x2 | 2 | debug/probe_mode.gd | open |
| i00b wire orphan look and dressing parts | PC edit x3 | 3 | main.gd PARTS | open |
| a01 re-queue (PC032, PC035, PC033) | PC and Claude | 4 | tablet_ui.gd, ready_room.gd, tablet_team_tint.gd | open, PC033 is still a stub |
| i01a to i01i PBR material pass (A) | Claude and PC | 5 | visual/material_*.gd, decal_scatter.gd, hub_builder.gd | open |
| i02a to i02f lighting overhaul (B) | Claude, PC, Duet | 6 | visual/gi_rig.gd, practical_fixtures.gd, lighting_pass.gd, viewmodel_camera.gd | open |
| i03a to i03h set dressing (C) | Claude, M5, M1, Strata, PC | 7 | data/prop_catalog.gd, world/prop_*.gd, props/*.gd | open |
| i04a to i04g weapons in hand (four weapons: carbine, pistol, SMG, knife; shotgun and marksman dropped) | Claude, Duet, PC | 8 | game/fp_weapon_model.gd, weapon_models.gd, viewmodel_arms.gd set_weapon_model (switching is Pipeline's guns slice) | open |
| i05a to i05g soldier on bots, FP arms | Claude, Duet | 9 | tools/blender/make_player_*.py, visual/team_mask_material.gd | open, pm03 moves from Duet to Claude |
| i06a to i06g hub concept rooms | Claude, PC | 10 | hub/room_*.gd, main.gd | open |
| i07a to i07f Rooftop Yard | M5, Claude, Duet | deferred | data/maps/rooftop_yard_layout.gd, maps/rooftop_*.gd | DEFERRED until after the hub demo (Ethan, 12:57 PM) |

### Dec 14, 1:20 PM ET: the hub demo (i08), demo first order

Ethan wants the hub demo THIS WEEK (12:57 PM): four rooms (range, armory, team locker, briefing room), an open yard, life and sound. Order of work is section 5 of briefs/i08_hub_demo.md; it re-orders i00 to i07 (i07 deferred). Steps added by i08:

| Job | Lane | Wave | Files | Status |
| --- | --- | --- | --- | --- |
| i08a demo_layout.gd (room rects, keep out check, DEMO_SHOTS, DEMO_WALK) | Claude | 1 | data/demo_layout.gd | open |
| i08b demo_tour.gd (walk path and frame capture) and i08c its PARTS line | Claude, PC | 1 | debug/demo_tour.gd, main.gd | open |
| i08d zipline 3 end retarget | PC | 1 | hub/hub_ziplines.gd | open |
| i08z neutral colours for the visible pieces (firing strip, holo target, course arrows, zipline arrows) | PC, one edit each | 1 | hub_builder.gd, weapons/range_targets.gd, hub/parkour_course.gd, hub/hub_ziplines.gd | open |
| i08e room_range.gd, room_armory.gd | Claude | 2 | hub/room_range.gd, room_armory.gd | open |
| i08f room_locker.gd, room_briefing.gd | Claude | 2 | hub/room_locker.gd, room_briefing.gd | open |
| i08g yard_dressing.gd | Claude | 2 | hub/yard_dressing.gd | open |
| i08n weapon_display.gd (sights and skins tables, racks) | Claude | 2 | game/weapon_display.gd | open |
| i08i npc_soldier, demo_life, npc_technician, npc_range_shooter | Claude | 3 | world/npc_*.gd, demo_life.gd | open |
| i08j course_runner and demo_course_path | Claude | 3 | world/course_runner.gd, data/demo_course_path.gd | open |
| i08k patrol_drone | Claude | 3 | world/patrol_drone.gd | open |
| i08l hub_ambience (room tones, reverb presets, procedural fallback) | Claude | 3 | audio/hub_ambience.gd, audio/reverb_zones.gd | open |
| i08m AnimController play_pose and clear_pose | Duet | 3, after k01e | game/anim_controller.gd | open |
| k03 demo idle clips (Kimodo) | KINETIC Art | 1 to 3 | kimodo (not in the repo) | open |
| k04 zipline clips (Kimodo) and the zipline anim state | KINETIC Art, Duet | after the demo unless the lead moves it up | kimodo, game/anim_controller.gd, player.gd | proposed |
| w11 SMG | Claude (Blender) | Blender lane | tools/blender/weapons | needs Ethan's OK on the reference render |
| i05h first person full body (head hidden) | Duet | 4 | game/fp_body.gd | open |
| i08p hub_navmesh.gd (baked NavigationRegion3D, lanes carved, door and lane checks, stuck watchdog; lead 1:33 PM) | Astra API | 3 | hub/hub_navmesh.gd | open |
| i08p2 hub_navmesh.gd PARTS line | PC | 3 | main.gd | open |
| i08q nav migration: moving NPCs on NavigationAgent3D, standing NPCs as obstacles | Astra API | 3, after i08p | hub/ambient_npcs.gd | open |
| i08q2 nav migration: drones avoidance only at a fixed height, rover on the navmesh | Astra API | 3 | hub/ambient_drones.gd | open |
| i08q3 sliding doors open for group nav_actor | PC | any | props/sliding_door.gd | open |
| i00d Effekseer on Godot 4.8 check (Windows and macOS exports; no plugin files committed) | Astra or Claude, Pipeline builds | after the demo | none committed | open |

Cut by the 12:22 PM rule or folded: a01f probe option and a01 unit test (folded into i00c), the k01 kimodo_validate and anim controller test follow-up (cut unless it gates the k01e build), every tuner, debug viewer, report and test-only job in the M1, M5 and Strata lanes. Kept as player visible: a02 team color side by side, a03 battle wear, a04 fixtures and sign.
