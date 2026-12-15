# crates/kinetic-client/src

This folder contains the Rust source code for the KINETIC client, which handles various aspects of the game's functionality including animations, atmosphere effects, audio, and more. Each file is responsible for a specific component or system within the game.

- `anim.rs`: Contains functions for framerate independent animation math such as springs, exponential smoothing, easing curves, keyframe tracks, and an analytic two bone IK solve.
- `atmosphere.rs`: Manages fixed-exposure facility lighting with optional costly effects like contrast adaptive sharpening, SMAA, and TAA.
- `audio.rs`: Handles procedural tactical soundscape generation, ensuring every cue is synthesized into a WAV file to avoid missing audio files during the demo.
- `camp.rs`: Defines the Kestrel forward camp outside Blackwater Ridge, focusing on non-colliding dressing that can be palette swapped for different factions.
- `facility.rs`: Provides a non-colliding architectural kit, surface wear, wayfinding, and tactical targets.
- `hud.rs`: Implements the minimal HUD elements such as crosshair, split timer, speedometer, and diegetic backup on the gun.
- `input.rs`: Manages mouse look and configurable binds, handling input edges that latch until consumed by the fixed step.
- `main.rs`: The entry point for the KINETIC client, initializing the game environment and loading necessary assets.
- `persist.rs`: Manages settings, keybinds, and personal-best ghost files, providing functions to load and save these configurations.
- `surface.rs`: Contains shared PBR palettes, mipmapped original textures, and chamfered modular meshes.
- `vfx.rs`: Handles various visual effects including muzzle flash, tracers, brass, smoke, sparks, grapple cable, ghost, and speed lines.
- `viewmodel.rs`: Manages the procedural first-person rig, data-driven from viewmodel_feel.ron, ensuring every motion layer is framerate independent and tunable during gameplay.
- `visual_review.rs`: Provides an opt-in deterministic render tour, saving actual GPU frames without modifying authored maps or player settings.
- `weapon_model.rs`: Defines the mechanical viewmodel kit with all four attachment mounts retaining their authored offsets.
- `world.rs`: Spawns training facility meshes, focusing on the PBR set while collision logic lives in the sim.
