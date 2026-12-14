id: T154
title: Loading screen 5/7: layout, progress bar and text nodes
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/main.rs crates/kinetic-client/src/loading_ui.rs
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
Create crates/kinetic-client/src/loading_ui.rs and add `mod loading_ui;` to main.rs.

Context: KINETIC client, Bevy 0.20.1, binary crate kinetic-client. Ethan approved this visual task (launch loading screen), so the usual no-visual-changes rule does not apply to it.
Rules for this chunk:
- Self-contained. Do not use types from other loading_* files; they do not exist on your base branch. A later merge pass wires everything together.
- The crate has #![deny(warnings)], so put #![allow(dead_code)] as the first line of the new file (the merge pass removes it). Keep cargo clippy clean: no functions with more than 7 parameters, no needless casts, no unwraps in systems.
- In main.rs add exactly one line, the mod declaration shown below, in alphabetical order among the existing mod lines. Change nothing else in main.rs.
- Start the new file with a //! doc comment. Plain ASCII only. Never use the em dash character.
- Run cargo test -p kinetic-client and make sure the new tests pass.

Look: near black full screen, terminal style text, thin progress bar near the bottom, one lore tip under it, a "PRESS ANY KEY" prompt once ready.
Contents:
1. Components: LoadingRoot, ArgusText, TipText, ProgressFill, ReadyPrompt (all `#[derive(Component)] pub struct X;`).
2. `#[derive(Resource, Default, Debug)] pub struct LoadingUiFrame { pub progress: f32, pub boot_text: String, pub tip: String, pub ready: bool }` (filled each frame by the merge pass).
3. `pub const BG: Color = Color::srgb(0.015, 0.02, 0.025);` `pub const TEXT: Color = Color::srgb(0.72, 0.86, 0.9);` `pub const DIM: Color = Color::srgb(0.42, 0.5, 0.54);`
4. `pub fn fill_percent(progress: f32) -> f32` = progress.clamp(0.0, 1.0) * 100.0.
5. `pub fn prompt_alpha(elapsed: f32) -> f32` = 0.45 + 0.45 * (elapsed * 3.0).sin().abs(), clamped 0..1.
6. `pub fn spawn_loading_ui(mut commands: Commands)`: init LoadingUiFrame; spawn LoadingRoot Node { width/height Val::Percent(100.0), position_type Absolute, flex_direction Column, justify_content FlexEnd, padding UiRect::all(Val::Px(48.0)), row_gap Val::Px(12.0) }, BackgroundColor(BG), GlobalZIndex(100). Children in this order:
   - ArgusText: Text::new(""), TextFont { font_size: 18.0, ..default() }, TextColor(TEXT), Node { margin bottom Val::Px(24.0) }.
   - Progress track: Node { width Val::Percent(100.0), height Val::Px(2.0) }, BackgroundColor(Color::srgba(1.0, 1.0, 1.0, 0.08)), with one child ProgressFill: Node { width Val::Percent(0.0), height Val::Percent(100.0) }, BackgroundColor(TEXT).
   - TipText: Text::new(""), TextFont size 15.0, TextColor(DIM).
   - ReadyPrompt: Text::new("PRESS ANY KEY"), TextFont size 14.0, TextColor(TEXT), Visibility::Hidden.
7. `pub fn apply_loading_ui(time: Res<Time>, frame: Res<LoadingUiFrame>, mut texts: ParamSet<(Query<&mut Text, With<ArgusText>>, Query<&mut Text, With<TipText>>)>, mut fill: Query<&mut Node, With<ProgressFill>>, mut prompt: Query<(&mut Visibility, &mut TextColor), With<ReadyPrompt>>)`: set ArgusText to frame.boot_text, TipText to frame.tip, fill width Val::Percent(fill_percent(frame.progress)), prompt visible only when frame.ready with alpha prompt_alpha(time.elapsed_secs()). Only write Text when the string changed (compare text.0).
8. `pub fn despawn_loading_ui(mut commands: Commands, q: Query<Entity, With<LoadingRoot>>)`.
Tests: fill_percent(-1)=0, (0.5)=50, (2)=100; prompt_alpha stays within 0..1 for elapsed 0..10 in 0.1 steps; a test that builds App::new() with MinimalPlugins, adds Startup system spawn_loading_ui, runs app.update(), and asserts exactly one LoadingRoot and one ProgressFill exist (query with app.world_mut().query_filtered::<Entity, With<LoadingRoot>>()).
