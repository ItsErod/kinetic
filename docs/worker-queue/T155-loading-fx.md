id: T155
title: Loading screen 6/7: scanlines and red and blue accent light
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/main.rs crates/kinetic-client/src/loading_fx.rs
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
Create crates/kinetic-client/src/loading_fx.rs and add `mod loading_fx;` to main.rs.

Context: KINETIC client, Bevy 0.20.1, binary crate kinetic-client. Ethan approved this visual task (launch loading screen), so the usual no-visual-changes rule does not apply to it.
Rules for this chunk:
- Self-contained. Do not use types from other loading_* files; they do not exist on your base branch. A later merge pass wires everything together.
- The crate has #![deny(warnings)], so put #![allow(dead_code)] as the first line of the new file (the merge pass removes it). Keep cargo clippy clean: no functions with more than 7 parameters, no needless casts, no unwraps in systems.
- In main.rs add exactly one line, the mod declaration shown below, in alphabetical order among the existing mod lines. Change nothing else in main.rs.
- Start the new file with a //! doc comment. Plain ASCII only. Never use the em dash character.
- Run cargo test -p kinetic-client and make sure the new tests pass.

Look: subtle CRT scanlines over the loading screen, a slow bright band drifting down, and soft red (Kestrel, left edge) and blue (Bastion, right edge) accent light that breathes.
Contents:
1. Components: `pub struct FxRoot;` `pub struct ScanBand;` `pub enum AccentSide { Red, Blue }` and `#[derive(Component)] pub struct AccentBar(pub AccentSide);`
2. `pub const SCANLINE_ROWS: usize = 160;` `pub const RED: Color = Color::srgb(0.9, 0.12, 0.08);` `pub const BLUE: Color = Color::srgb(0.1, 0.38, 0.95);`
3. `pub fn accent_alpha(t: f32, side: &AccentSide) -> f32`: base 0.16 + 0.08 * (t * 1.6 + phase).sin(), phase 0.0 for Red and std::f32::consts::PI for Blue.
4. `pub fn band_top_percent(t: f32) -> f32` = (t * 12.0) % 110.0 - 10.0 (drifts from -10 to 100 percent).
5. `pub fn spawn_loading_fx(mut commands: Commands)`: FxRoot Node { width/height Val::Percent(100.0), position_type Absolute }, GlobalZIndex(105), Pickable::IGNORE if available else skip it. Children:
   - SCANLINE_ROWS rows: Node { position_type Absolute, top Val::Percent(i as f32 * 100.0 / SCANLINE_ROWS as f32), width Val::Percent(100.0), height Val::Px(1.0) }, BackgroundColor(Color::srgba(0.0, 0.0, 0.0, 0.22)).
   - ScanBand: Node { position_type Absolute, width Val::Percent(100.0), height Val::Px(90.0), top Val::Percent(-10.0) }, BackgroundColor(Color::srgba(0.6, 0.8, 1.0, 0.025)).
   - AccentBar(Red): Node { position_type Absolute, left Val::Px(0.0), top 0, width Val::Px(6.0), height Val::Percent(100.0) }, BackgroundColor(RED with alpha 0.16). AccentBar(Blue): same at right Val::Px(0.0) with BLUE.
6. `pub fn animate_loading_fx(time: Res<Time>, mut band: Query<&mut Node, With<ScanBand>>, mut bars: Query<(&AccentBar, &mut BackgroundColor)>)`: move the band with band_top_percent, set each bar color alpha with accent_alpha.
7. `pub fn despawn_loading_fx(mut commands: Commands, q: Query<Entity, With<FxRoot>>)`.
Tests: accent_alpha stays within 0.07..0.25 for t in 0..20 (step 0.1) for both sides; red and blue are out of phase (assert (accent_alpha(0.98, Red) - accent_alpha(0.98, Blue)).abs() > 0.1); band_top_percent stays within -10..100; App test with MinimalPlugins that runs spawn_loading_fx once and finds SCANLINE_ROWS + 3 descendant nodes under FxRoot (count entities with Node minus the root).
