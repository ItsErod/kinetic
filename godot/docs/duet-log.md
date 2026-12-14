# Duet worker log

One line per job: job, status, wiring.

- D01 team_manager.gd: done, gated on linux (import, test_team_manager, smoke). Wiring: autoload named TeamManager or child of main; joins group "team_manager".
- D02 spawn_system.gd: done, gated on linux (import, test_spawn_system, smoke). Wiring: child of main or autoload named SpawnSystem; joins group "spawn_system"; spawn points are Node3D in groups "spawn_red" and "spawn_blue".
