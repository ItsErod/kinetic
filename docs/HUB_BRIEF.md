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

## Realism pass

Ethan asked for photo realistic. The pass was written by local Codex in small chunks and each chunk had to pass fmt, check, tests and a release render smoke test.

- Ultra camera stack: TAA, contrast adaptive sharpening, light motion blur, higher SSAO and SSR quality, subtle bloom.
- Warm low dusk sun with 4096 shadow maps and tighter cascades.
- Dark wet concrete floor from the shared concrete textures plus near mirror puddles so SSR shows reflections.
- Volumetric sodium spotlights and a camp fog volume.
- Holo banner and spawn pad fixed so they emit.
- Poly Haven CC0 models for crates, barrels, ammo boxes, utility boxes, shelves, signs, pipes and concrete barriers.
- Procedural corrugation and weave normal maps for containers and tents.
- Dusk sky cube map.

Still needed for true photo realism: scanned PBR texture sets, an HDRI or atmosphere sky, many more hero props, decals and grime, and real character and vehicle meshes.
