# crates/kinetic-sim/src

This folder contains the core simulation logic for the KINETIC game, which is deterministic and runs on both the Bevy client and headless server. It handles fixed-timestep physics, player movement, weapon mechanics, and ghost recording without any rendering or window management.

- `lib.rs`: Contains the main module with functions to drive the simulation's ticking mechanism. It ensures that all parts of the simulation are synchronized across different environments.

- `sim.rs`: Implements the fixed-timestep logic for players, weapons, gauntlet clocks, and ghost recorders. This includes handling various player actions like jumping, sliding, mantling, and grappling.

- `tests.rs`: Provides comprehensive tests to ensure the correctness of the parkour and gauntlet rules within the simulation. These tests cover scenarios such as missed targets, wall running, and grenade explosions.

- `world.rs`: Manages static course geometry, including raycasting and kinematic collision detection. The player is modeled as a vertical capsule, and motion is sub-stepped to prevent tunneling through walls during actions like grappling zips.
