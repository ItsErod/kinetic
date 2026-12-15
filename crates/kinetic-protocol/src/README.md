# crates/kinetic-protocol/src

This folder contains Rust code defining shared schemas, network messages, map data, settings, viewmodels, and weapons for the KINETIC game. These components facilitate communication between different parts of the game, including the client, server, and modded content.

- `lib.rs`: Shared, serialization-friendly schemas for KINETIC with no renderer or simulation.
- `map.rs`: Training-facility and gauntlet map schema, plus the shipped course.
- `net.rs`: Client and server messages for the v0.2.0 social hub and Arena PvP.
- `run.rs`: Gauntlet ghosts, splits, and leaderboard row used by v0.2.0.
- `settings.rs`: Local settings editable via a wrist tablet in v0.2.0.
- `viewmodel.rs`: First-person animation tunables for weapons.
- `weapon.rs`: Data-driven weapon, attachment socket, and camo definitions.
