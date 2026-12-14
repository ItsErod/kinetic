id: T151
title: Loading screen 2/7: asset and warmup progress tracker
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/main.rs crates/kinetic-client/src/loading_progress.rs
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
Create crates/kinetic-client/src/loading_progress.rs and add `mod loading_progress;` to main.rs.

Context: KINETIC client, Bevy 0.20.1, binary crate kinetic-client. Ethan approved this visual task (launch loading screen), so the usual no-visual-changes rule does not apply to it.
Rules for this chunk:
- Self-contained. Do not use types from other loading_* files; they do not exist on your base branch. A later merge pass wires everything together.
- The crate has #![deny(warnings)], so put #![allow(dead_code)] as the first line of the new file (the merge pass removes it). Keep cargo clippy clean: no functions with more than 7 parameters, no needless casts, no unwraps in systems.
- In main.rs add exactly one line, the mod declaration shown below, in alphabetical order among the existing mod lines. Change nothing else in main.rs.
- Start the new file with a //! doc comment. Plain ASCII only. Never use the em dash character.
- Run cargo test -p kinetic-client and make sure the new tests pass.

Goal: a 0..1 progress number tied to real asset loading plus a short GPU pipeline warmup.
Contents:
1. `pub const WARMUP_FRAMES: u32 = 30;` (frames rendered after startup, covers shader and pipeline compilation)
2. `#[derive(Resource, Default)] pub struct LoadingTracker { pub handles: Vec<UntypedHandle>, pub warm_frames: u32 }` with `pub fn track<A: Asset>(&mut self, handle: &Handle<A>)` that pushes handle.clone().untyped().
3. `#[derive(Resource, Default, Debug)] pub struct MeasuredProgress(pub f32);`
4. `pub fn progress_fraction(loaded: usize, total: usize, warm_frames: u32) -> f32`: asset part = 1.0 if total == 0 else loaded as f32 / total as f32; warm part = (warm_frames as f32 / WARMUP_FRAMES as f32).min(1.0); return (0.8 * asset part + 0.2 * warm part).clamp(0.0, 1.0).
5. `pub fn count_loaded(server: &AssetServer, handles: &[UntypedHandle]) -> usize`: count handles where server.is_loaded_with_dependencies(handle.id()) is true, or where server.get_load_state(handle.id()) is Some(LoadState::Failed(_)) (a failed asset must never block loading).
6. `pub fn measure_loading(server: Res<AssetServer>, mut tracker: ResMut<LoadingTracker>, mut out: ResMut<MeasuredProgress>)`: tracker.warm_frames = tracker.warm_frames.saturating_add(1); let loaded = count_loaded(&server, &tracker.handles); out.0 = progress_fraction(loaded, tracker.handles.len(), tracker.warm_frames).
Tests: progress_fraction(0, 0, 0) == 0.8; (0, 0, WARMUP_FRAMES) == 1.0; (1, 2, 0) is about 0.4; (5, 4, 999) == 1.0 (clamped); result never below 0.
