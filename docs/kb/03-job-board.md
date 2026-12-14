# Job board

Grouped by worker. Each worker edits only its own section, so edits never conflict. Statuses:
`queued`, `in progress`, `done, awaiting review` (on the worker branch), `merged` (on godot-port),
`merged to godot-claude` (passed review, reaches godot-port on the next fast-forward), `failed, needs redo`, `dropped`.

The KINETIC bot keeps the Claude Code, Strata, M1 and M5 sections current (those workers do not write docs).
Claude Duet keeps its own section current. Snapshot taken Dec 13, 2026, 9:20 PM ET.

Before you start a job, search this file for the file path it creates. If another worker already has it,
skip it and note `dropped (duplicate of <id>)`.

## Claude Code (PC, branch godot-claude, integrator)

Chunks c01 to c20, then up to 10 self-proposed jobs until 9:30 AM ET Dec 14, plus the review and merge pass.

| Job | Title | Status | Commit |
| --- | --- | --- | --- |
| c01 | PSX post process | done | 1fe2bf1 |
| c02 | Hub graybox | done | a9a8a1e |
| c03 | Player basic movement | done | 44f11b2 |
| c04 | Slide | done | 843063f |
| c05 | Wall run | done | f12eafd |
| c06 | Mantle | done | d12769c |
| c07 | Range targets | done | ee7cb7b |
| c08 | Carbine (gun) | done | edbbec6 |
| c09 | Wrist tablet | done | 1358e1d |
| c10 | PSX meshes and props | done | 5e0db52 |
| c11 | Integration (PARTS wiring) | done | 428bd58 |
| c12 | Wire F5 debug menu and the M1 and M5 scripts | queued |  |
| c13 | HUD | queued |  |
| c14 | Pause and settings menu | queued |  |
| c15 | Red and blue neon lighting pass | queued |  |
| c16 | Movement feel | queued |  |
| c17 | Carbine feel | queued |  |
| c18 | Audio | queued |  |
| c19 | Timed range challenge loop | queued |  |
| c20 | Boot flow and loading screen | queued |  |

## Strata (local model on the PC)

Fixed Dec 13 (thinking mode off, certificate warning no longer read as a crash). Being restarted on small
s-prefixed jobs that do not overlap Claude: tests, a performance overlay, tools. Rows get added here as the jobs are queued.

| Job | Title | Status | Commit |
| --- | --- | --- | --- |
| (none yet) | | | |

## M1 Pro (qwen2.5-coder 14b, branch godot-mac)

| Job | Title | Status |
| --- | --- | --- |
| G001 | Debug menu core (F5) | merged |
| G001b | Debug menu core, redo | merged |
| G002 | Debug menu toggles | merged |
| G003 | Debug menu actions | merged |
| G004 | HUD crosshair and ammo counter | failed, needs redo |
| G005 | Wrist tablet UI pages | failed, needs redo |
| G006 | Settings menu | failed, needs redo |
| G007 | Pause menu | failed, needs redo |
| G008 | Audio bus setup | merged |
| G009 | Kill feed UI | failed, needs redo |
| G010 | Scoreboard UI | merged (Claude fix) |
| G011 | Match timer | merged to godot-claude (Claude fix) |
| G012 | Crosshair hit marker | failed, needs redo |
| G013 | Footstep audio by surface | merged to godot-claude (Claude fix) |
| G014 | Ammo pickup prop | done, awaiting review |
| G015 | Respawn manager | in progress |
| G016 | Team color helper | queued |
| G017 | Rain splash particles | queued |
| G018 | Neon sign flicker | queued |
| G019 | Sliding door prop | queued |
| G020 | Elevator platform prop | queued |
| G021 | Training range score tracker | queued |
| G022 | Input rebinding UI | queued |
| G023 | FPS counter option | queued |
| G024 | Loading screen tips | queued |
| G025 | Floating damage numbers | queued |
| G026 | Speed lines overlay | queued |
| G027 | Screen shake helper | queued |
| G028 | Ambient hub audio bed | queued |
| G029 | Parkour split timer | queued |
| G030 | Damage vignette | queued |
| G031 | World objective marker | queued |

## M5 Pro (qwen3.8 27b, branch godot-m5)

| Job | Title | Status |
| --- | --- | --- |
| M5001 | Match state machine | merged to godot-claude (passed gate) |
| M5002 | Match results data model | merged to godot-claude (passed gate) |
| M5003 | Health and armor component | merged to godot-claude (passed gate) |
| M5004 | Floating damage numbers | merged to godot-claude (passed gate) |
| M5005 | Damage types and resistances | merged to godot-claude (passed gate) |
| M5006 | Weapon stats resource | done, awaiting review |
| M5007 | Procedural recoil pattern resource | done, awaiting review |
| M5008 | Bullet tracer and impact decals | failed, needs redo |
| M5009 | Camera FOV kick and head bob | done, awaiting review |
| M5010 | Screen shake service | done, awaiting review |
| M5011 | Interaction prompt | failed, needs redo |
| M5012 | Config persistence service | done, awaiting review |
| M5013 | Localization string table | done, awaiting review |
| M5014 | Footstep surface lookup | done, awaiting review |
| M5015 | Rain and wind ambience controller | in progress |
| M5016 | Neon light flicker manager | queued |
| M5017 | Minimap data provider | queued |
| M5018 | Capture zone objective | queued |
| M5019 | Killcam stub | queued |
| M5020 | Scoreboard data model | queued |
| M5021 | Cooldown manager | queued |
| M5022 | Generic node pool | queued |
| M5023 | Trigger volume | queued |
| M5024 | Parkour course checkpoint tracker | queued |
| M5025 | Rain splash particles | queued |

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
| D12 | Tablet loadout page | done, awaiting review (5f28560) |
| D13 | Tablet stats page | done, awaiting review (6375206) |
| D14 | Tablet map page | done, awaiting review (a06371c) |
| D15 | Nanobot assembly effect | done, awaiting review (2148b98) |
| D16 | Neon sign builder | done, awaiting review (0eedda7) |
| D17 | Range bot waypoint navigation and cover | done, awaiting review (92f5b74; KB edits in the next commit) |
| D18 | Team score banner | done, awaiting review (9bef50c) |
| D19 | Offline leaderboard mock | done, awaiting review (db702f5) |
| D20 | docs/duet-handoff.md | done, awaiting review (cebca7a) |
| D21 | Player body model: code-built low-poly soldier on a humanoid Skeleton3D (Ethan priority batch) | done, awaiting review (3cd1843) |
| D22 | Animation controller: AnimationTree state machine with code-built clips and an optional glb loader | done, awaiting review (3fc8d74) |
| D23 | First-person body awareness (Mirror's Edge style legs and torso) | done, awaiting review (316b012) |
| D24 | Viewmodel arms and carbine animations | in progress |
| D25 | Parkour animations (slide, wallrun lean, hand plants, ledge hang, landing roll, slide kick) | queued |
| D26 | Third-person bodies for bots and remote players with upper-body aim and fire | queued |
| D27 | Animation debug viewer | queued |
| D28 | Animation gate test and docs | queued |
| D31 | Bridge range bot hits and deaths into game_events (game/duet_event_bridge.gd) | done, awaiting review (882ffa3) |
| D32 | Team spawn markers on the red and blue sides (game/team_spawn_markers.gd) | queued, after D21 to D28 |
| D33 | Teamed range bot squad with waypoints and cover (ai/bot_squad.gd) | queued, after D21 to D28 |
| D34 | Run submitter: best times to profile and leaderboard (online/run_submitter.gd) | queued, after D21 to D28 |
| D35 | Ghost race against your best run (game/ghost_race.gd) | queued, after D21 to D28 |
| D36 | Tablet leaderboard page (tablet/page_leaderboard.gd) | queued, after D21 to D28 |
| D37 | Tablet profile page: callsign and team preference (tablet/page_profile.gd) | queued, after D21 to D28 |
| D38 | Spawn protection shield and nanobot spawn effect (fx/spawn_protection_fx.gd) | queued, after D21 to D28 |
| D39 | Duet end to end integration test (tests/duet/test_duet_integration.gd) | queued, after D21 to D28 |
| D40 | Duet architecture doc update for D12 to D29 (godot/docs/duet-architecture.md) | queued, after D21 to D28 |

## Unassigned ideas

Anyone may append a line here. The KINETIC bot assigns them.

- Ledge hang and shimmy (design round 4 and 6).
- F3 perf and speedrun telemetry overlay.
