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
