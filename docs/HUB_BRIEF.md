# Hub pass brief: Kestrel forward camp

Goal: make the training hub look polished and visually complete, built as the Kestrel forward camp outside Blackwater Ridge, the abandoned Northern Federal Republic secret base, in the 2080s.

## Look

- Blade Runner 2049 meets Titanfall. Battle-tested military facility, grim and serious.
- Rainy dusk, wet reflective ground, volumetric fog, sodium and neon practical lights, red rim lighting.
- Holographic signage, scoreboards, propaganda posters, PA speakers, drones overhead.
- The Blackwater Ridge wall and blast gate loom in the distance at the end of the gauntlet.
- ARGUS terminals, containers, sandbags, barriers, tents, floodlights, cables, crates, parked vehicles.
- Nanobot assembly spawn pad, arms dealer stall (neutral trader NPC spot).
- Range with lane markers and pop-up target rails. Parkour course with wallrun chevrons, ledge glow, vault and mantle edges and a zipline cable.

## Structure

- All new dressing lives in `crates/kinetic-client/src/camp.rs`, spawned by `camp::spawn` after `facility::spawn`.
- Dressing is non-colliding. The collision map in `kinetic-protocol` is unchanged, so movement, gameplay and tests stay the same.
- Faction colors come only from `CampPalette`. `ACTIVE_CORP` is Kestrel (red). Bastion (blue) is a palette swap through `CampPalette::for_corp(Corp::Bastion)`.
- Each feature is its own `spawn_*` function: ground, perimeter, tents and lights, range dressing, parkour dressing, signage, base wall, drones, rain.
- Dusk lighting lives in `atmosphere.rs` and `main.rs` (fog, exposure, sky, ambient, sun).

## Rules

- Never use or reference the restricted model files (the NoAI tagged model and the git-ignored dummies file).
- No em dashes anywhere.
- `cargo fmt`, `cargo check --workspace --all-targets` with no new warnings, and `cargo test --workspace` must pass.
- Keep it fast: uncapped on the RTX 5080, shadows off on decorative lights, simple meshes.

## How it was built

The code was written on Ethan's PC by local Codex (gpt-oss:20b through Ollama) in small chunks, one feature per run, with cargo check and tests after each run and a revert on failure.
