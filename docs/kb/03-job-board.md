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
| c39 | Dusk sky and city skyline backdrop | P6 look | queued | brief: c39_skyline_backdrop; main file godot/scripts/hub/skyline_backdrop.gd |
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
| M5046 | Storm lightning | P6 look | queued | file godot/scripts/world/storm_lightning.gd |
| M5047 | Fog mood controller | P6 look | queued | file godot/scripts/world/fog_mood_controller.gd |
| M5048 | Steam vents | P6 look | queued | file godot/scripts/world/steam_vent_fx.gd |
| M5049 | Sweeping searchlights | P6 look | queued | file godot/scripts/world/searchlight_sweep.gd |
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
