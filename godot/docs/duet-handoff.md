# Claude Duet handoff

What Claude Duet built on branch `godot-duet`, how each file plugs into `main.gd` PARTS, and what is still missing.
Every script has a "Wiring:" note at its top and a headless self test in `godot/tests/duet/test_<name>.gd`
(run with `godot --headless --path godot -s res://tests/duet/test_<name>.gd`, exits 0 on pass).
API details per script: `godot/docs/duet-architecture.md`. Job log: `godot/docs/duet-log.md`.

## How Duet scripts plug in

`main.gd` instances every PARTS path with `load(path).new()` and adds it as a child of Main. Every Duet script works
that way (or as a child of another part) and finds the others by group, so none of them needs an autoload.
Scripts that say "autoload or child of main" behave the same both ways.

Suggested PARTS additions, after the current list (order matters only where noted):

```
"res://scripts/game/team_manager.gd",        # before anything that reads teams
"res://scripts/save/profile_store.gd",       # before stats_tracker and the tablet pages
"res://scripts/save/stats_tracker.gd",
"res://scripts/net/leaderboard_mock.gd",     # before leaderboard_client; drop it once the API is live
"res://scripts/online/leaderboard_client.gd",
"res://scripts/game/spawn_system.gd",
"res://scripts/game/ping_system.gd",
"res://scripts/game/ghost_replay.gd",
"res://scripts/hub/neon_signs.gd",           # after hub_builder
"res://scripts/match/team_score_banner.gd",
```

Match-only parts (`mode_tdm.gd`) are added when a match starts. Bots, effects and tablet pages are children of
other nodes, not PARTS entries (see the table).

## Files

| Job | File | Plugs in as | Groups it joins |
| --- | --- | --- | --- |
| D01 | scripts/game/team_manager.gd | PARTS entry (or autoload TeamManager) | team_manager; members get team_red / team_blue and meta team |
| D02 | scripts/game/spawn_system.gd | PARTS entry (or autoload SpawnSystem) | spawn_system; reads spawn_red / spawn_blue |
| D03 | scripts/game/mode_tdm.gd | child of main when a TDM match starts, then start_match() | game_mode, mode_tdm |
| D04 | scripts/ai/range_bot.gd | child of the firing range, one per bot | range_bots, damageable |
| D05 | scripts/save/profile_store.gd | PARTS entry (or autoload ProfileStore) | profile_store |
| D06 | scripts/save/stats_tracker.gd | PARTS entry (or autoload StatsTracker) | stats_tracker |
| D07 | scripts/online/leaderboard_client.gd | PARTS entry (or autoload LeaderboardClient) | leaderboard_client |
| D08 | scripts/game/ghost_replay.gd | PARTS entry or child of a run course | ghost_replay |
| D09 | scripts/game/ping_system.gd | PARTS entry | ping_system |
| D10 | scripts/fx/team_light_rig.gd | TeamLightRig.attach(character, team) via preload | team_light_rigs |
| D12 | scripts/tablet/page_loadout.gd | child of the wrist tablet SubViewport root | tablet_pages |
| D13 | scripts/tablet/page_stats.gd | child of the wrist tablet SubViewport root | tablet_pages |
| D14 | scripts/tablet/page_map.gd | child of the wrist tablet SubViewport root | tablet_pages |
| D15 | scripts/fx/nanobot_assembly.gd | preload helper: assemble(node) / disassemble(node) | nanobot_fx |
| D16 | scripts/hub/neon_signs.gd | PARTS entry after hub_builder | neon_sign_builder; signs join neon_signs |
| D17 | scripts/ai/bot_nav.gd | child of the firing range; drive(bot) per range bot | bot_nav; reads bot_waypoints / bot_cover |
| D18 | scripts/match/team_score_banner.gd | PARTS entry (CanvasLayer, hidden until a match starts) | team_score_banner |
| D19 | scripts/net/leaderboard_mock.gd | PARTS entry before leaderboard_client | leaderboard_mock |

Docs: D11 `godot/docs/duet-architecture.md`, D20 this file. Status for bots.erod.dev: `.duet/status.json`.

## Contracts other parts can rely on

- Teams are the strings "red" and "blue". Colors: red #ff2a3a, blue #2a7bff (team_manager.gd constants).
- Game events go through any node in group `game_events` (signal table in docs/kb/02-architecture.md).
  Duet listeners accept fewer arguments than listed and pick up emitters added later.
- Wrist tablet pages: a 512 x 320 Control in group `tablet_pages` with `page_title`, `refresh()`,
  `handle_action("up" | "down" | "left" | "right" | "accept" | "back") -> bool` and an `active` flag.
- Best course times: profile_store section `range_times` = {course_id: best ms}.
- range_bot routes: `set_patrol_path(path, snap := true)`; snap false keeps the bot in place.

## Known gaps

1. **Tablet tabs:** the wrist tablet (ui/wrist_tablet.gd, Claude Code) shows one fixed page. The Duet pages need a
   host that adds them to its SubViewport, sets `active` on the visible one and passes input through
   `handle_action`. That belongs to the tablet owner (or the G005 redo), so Duet did not build it.
2. **Event emitters:** nothing in the game emits `kill`, `shot_hit`, `run_started` or `run_finished` yet, so
   stats, mode_tdm scoring and ghost auto record only react in tests. Range bot deaths are bridged in D21.
3. **Team spawn points:** the hub has `player_spawn` but no `spawn_red` / `spawn_blue`; spawn_system falls back to
   nothing until D22 (team spawn markers) or a map builder adds them.
4. **Tuning numbers:** Duet keeps numbers as `@export` defaults (matching tuning.gd where a value exists).
   Open question: docs/kb/questions/20261213-2130-duet-tuning-numbers.md.
5. **Loadout slots:** answered by Ethan (05-decisions 2026-12-13 10:00 PM ET): four slots, primary, sidearm, blade,
   tactical. page_loadout saves ids in that order; old three id loadouts load with the blade default (combat_knife; blades follow 00-vision.md: combat knife, katana, tactical axe).
6. **Nanobot look:** D15 builds the mesh from flying particles and fades the real mesh in. The spec also mentions a
   wireframe outline stage; that is not in yet.
7. **Map page layout:** with nothing in group `map_geometry`, page_map draws a sketch of the graybox hub from the
   hub_builder numbers (120 m square, red west, blue east, parkour north, range south). Real geometry shows once
   the hub adds its walls to `map_geometry`.
8. **Neon overlap:** G018 (M1) and M5016 (M5) are flicker jobs; D16 is a sign builder with its own flicker. The
   first merged flicker manager can drive D16 signs through `set_flicker()` or the `neon_signs` group.
9. **Online API:** leaderboard_client has only been run against canned replies and the D19 mock. The real
   api.kinetic.erod.dev routes are a guess (POST /v1/runs, GET /v1/leaderboards/<map>/top).
10. **bot_nav line of sight** uses physics rays, so call `rebuild()` after the level has run one physics frame
    when waypoints are placed in the same frame as the walls.
11. **Branch base:** D01 to D16 were written on an older godot-port (95acf02); the one-time kb merge (ffeb003)
    brought godot-duet up to the kb branch. The review pass skips merge commits, which is expected.
12. **Gate:** Duet gates on Linux (import, its own test, smoke). The Windows gate.ps1 still runs in the PC review.
13. **Animation guesses (D21 to D28):** code-built soldiers, armor and viewmodel are placeholders until Blender models
    land in res://assets/local/models/; parkour hand plant heights are guesses when the anim state has no
    mantle_height; the third person soldier holds no weapon until D31 weapon_models exists; the F12 viewer leaves
    player input running while open; the first person body hides its arms (the viewmodel shows them).
