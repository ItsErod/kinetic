id: T156
title: Loading screen 7/7: merge pass, wire Loading state before the hub
worker: pc
status: hold
crate: kinetic-client
files: crates/kinetic-client/src/main.rs crates/kinetic-client/src/loading_state.rs crates/kinetic-client/src/loading_progress.rs crates/kinetic-client/src/loading_text.rs crates/kinetic-client/src/loading_logo.rs crates/kinetic-client/src/loading_ui.rs crates/kinetic-client/src/loading_fx.rs
branch:
result:
---
HOLD: do not run until worker branches T150 to T155 are merged into the worker base branch. Then set status to open.
Context: KINETIC client, Bevy 0.20.1. Ethan approved this visual task. Plain ASCII, never the em dash character, keep clippy clean.

1. Remove the #![allow(dead_code)] line from all six loading_*.rs files, deleting anything that is then truly unused.
2. In main.rs App setup: .init_state::<loading_state::AppState>(), .init_resource::<loading_state::LoadingClock>(), .init_resource::<loading_state::LoadingProgress>(), .init_resource::<loading_progress::LoadingTracker>(), .init_resource::<loading_progress::MeasuredProgress>().
3. Startup: add (loading_ui::spawn_loading_ui, loading_logo::spawn_logo, loading_fx::spawn_loading_fx) as a separate add_systems call. Keep the existing hub Startup chain (the hub spawns behind the opaque loading screen so its assets load now), but remove lock_cursor from that chain.
4. Add fn build_loading_frame(clock: Res<LoadingClock>, progress: Res<MeasuredProgress>, mut shared: ResMut<LoadingProgress>, mut frame: ResMut<LoadingUiFrame>) in loading_state.rs: shared.0 = progress.0; frame.progress = progress.0; frame.boot_text = loading_text::boot_text_at(clock.elapsed); frame.tip = loading_text::tip_at(clock.elapsed).to_string(); frame.ready = progress.0 >= 1.0 && clock.elapsed >= MIN_LOADING_SECS.
5. Update, all with .run_if(in_state(AppState::Loading)) as one chain: tick_loading_clock, loading_progress::measure_loading, build_loading_frame, loading_ui::apply_loading_ui, loading_logo::animate_logo, loading_fx::animate_loading_fx, advance_loading.
6. OnExit(AppState::Loading): despawn_loading_ui, despawn_logo, despawn_loading_fx. OnEnter(AppState::Hub): lock_cursor.run_if(visual_review::interactive).
7. Gate gameplay input: input::simulate and input::look_and_buttons also get .run_if(in_state(AppState::Hub)). When KINETIC_VISUAL_REVIEW style capture is enabled (visual_review::enabled), skip loading: add a Startup system that sets NextState to Hub when visual_review::enabled returns true, so screenshot runs are unchanged.
8. Track the hub assets: wherever facility.rs, world.rs or viewmodel.rs call asset_server.load, also call tracker.track(&handle) on ResMut<LoadingTracker> if it is easy; if no file assets exist the bar follows the warmup frames only, which is fine.
9. Keep the T150 transition tests passing and add one test that the full schedule (MinimalPlugins + StatesPlugin + the loading resources and the step 5 chain without UI systems) reaches Hub within 600 updates when progress is forced to 1.0 and elapsed to 5.0.
Run cargo test and cargo clippy for the workspace.
