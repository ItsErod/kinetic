id: T150
title: Loading screen 1/7: AppState and exit rule with tests
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/main.rs crates/kinetic-client/src/loading_state.rs
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
Create crates/kinetic-client/src/loading_state.rs and add `mod loading_state;` to main.rs.

Context: KINETIC client, Bevy 0.20.1, binary crate kinetic-client. Ethan approved this visual task (launch loading screen), so the usual no-visual-changes rule does not apply to it.
Rules for this chunk:
- Self-contained. Do not use types from other loading_* files; they do not exist on your base branch. A later merge pass wires everything together.
- The crate has #![deny(warnings)], so put #![allow(dead_code)] as the first line of the new file (the merge pass removes it). Keep cargo clippy clean: no functions with more than 7 parameters, no needless casts, no unwraps in systems.
- In main.rs add exactly one line, the mod declaration shown below, in alphabetical order among the existing mod lines. Change nothing else in main.rs.
- Start the new file with a //! doc comment. Plain ASCII only. Never use the em dash character.
- Run cargo test -p kinetic-client and make sure the new tests pass.

Contents of loading_state.rs:
1. `#[derive(States, Default, Debug, Clone, Copy, PartialEq, Eq, Hash)] pub enum AppState { #[default] Loading, Hub }`
2. `pub const MIN_LOADING_SECS: f32 = 1.5;` and `pub const AUTO_CONTINUE_SECS: f32 = 4.0;`
3. `#[derive(Resource, Default, Debug)] pub struct LoadingClock { pub elapsed: f32 }`
4. `#[derive(Resource, Default, Debug)] pub struct LoadingProgress(pub f32);` (0.0 to 1.0)
5. `pub fn should_exit_loading(elapsed: f32, progress: f32, any_input: bool) -> bool`:
   false if progress < 1.0 or elapsed < MIN_LOADING_SECS; otherwise true if any_input or elapsed >= AUTO_CONTINUE_SECS.
6. `pub fn tick_loading_clock(time: Res<Time>, mut clock: ResMut<LoadingClock>)` adds time.delta_secs().
7. `pub fn advance_loading(clock: Res<LoadingClock>, progress: Res<LoadingProgress>, keys: Res<ButtonInput<KeyCode>>, mouse: Res<ButtonInput<MouseButton>>, mut next: ResMut<NextState<AppState>>)`:
   any_input = keys.get_just_pressed().next().is_some() || mouse.get_just_pressed().next().is_some(); if should_exit_loading(...) then next.set(AppState::Hub).
8. `pub fn loading_plugin_for_tests(app: &mut App)` that does app.init_state::<AppState>().init_resource::<LoadingClock>().init_resource::<LoadingProgress>().add_systems(Update, advance_loading.run_if(in_state(AppState::Loading)));

Tests in #[cfg(test)] mod tests:
- should_exit_loading: (0.5, 1.0, true) false; (2.0, 0.6, true) false; (2.0, 1.0, false) false; (2.0, 1.0, true) true; (4.5, 1.0, false) true.
- state transition test: App::new(), add MinimalPlugins and bevy::state::app::StatesPlugin, insert_resource(ButtonInput::<KeyCode>::default()) and ButtonInput::<MouseButton>::default(), call loading_plugin_for_tests(&mut app). app.update(); assert state is Loading (read with app.world().resource::<State<AppState>>().get()). Then set LoadingClock.elapsed = 5.0 and LoadingProgress(1.0) through app.world_mut().resource_mut, call app.update() twice, assert state is Hub.
- a second transition test: progress 0.5, elapsed 10.0, two updates, still Loading.
