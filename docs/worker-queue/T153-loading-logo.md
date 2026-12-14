id: T153
title: Loading screen 4/7: nanobot particle logo assembly
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/main.rs crates/kinetic-client/src/loading_logo.rs
branch:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
Create crates/kinetic-client/src/loading_logo.rs and add `mod loading_logo;` to main.rs.

Context: KINETIC client, Bevy 0.20.1, binary crate kinetic-client. Ethan approved this visual task (launch loading screen), so the usual no-visual-changes rule does not apply to it.
Rules for this chunk:
- Self-contained. Do not use types from other loading_* files; they do not exist on your base branch. A later merge pass wires everything together.
- The crate has #![deny(warnings)], so put #![allow(dead_code)] as the first line of the new file (the merge pass removes it). Keep cargo clippy clean: no functions with more than 7 parameters, no needless casts, no unwraps in systems.
- In main.rs add exactly one line, the mod declaration shown below, in alphabetical order among the existing mod lines. Change nothing else in main.rs.
- Start the new file with a //! doc comment. Plain ASCII only. Never use the em dash character.
- Run cargo test -p kinetic-client and make sure the new tests pass.

Look: the word KINETIC builds itself from small glowing squares (nanobots) that fly in from a scattered ring, start as hollow outlines (wireframe) and then fill solid.
Contents:
1. 5x7 bitmap glyphs: `const GLYPH_K: [u8; 7]`, GLYPH_I, GLYPH_N, GLYPH_E, GLYPH_T, GLYPH_C (each row is the low 5 bits, bit 4 is the leftmost pixel). `pub const LOGO_WORD: [[u8; 7]; 7] = [GLYPH_K, GLYPH_I, GLYPH_N, GLYPH_E, GLYPH_T, GLYPH_I, GLYPH_C];`
2. `pub const CELL_PX: f32 = 10.0;` `pub const PARTICLE_PX: f32 = 7.0;` `pub const LETTER_GAP_CELLS: f32 = 1.0;`
3. `pub fn logo_targets(cell: f32) -> Vec<Vec2>`: one point per lit pixel, x grows right and y grows down, letter i starts at x = i * (5.0 + LETTER_GAP_CELLS) * cell, then shift all points so their bounding box is centered on (0, 0).
4. `pub fn scatter_start(index: usize) -> Vec2`: deterministic, no rand crate. Angle = index as f32 * 2.399963 (golden angle), radius = 380.0 + ((index * 7919) % 220) as f32. Return Vec2::new(angle.cos(), angle.sin()) * radius.
5. `pub fn ease_out_cubic(t: f32) -> f32` with t clamped to 0..1.
6. `pub fn particle_progress(elapsed: f32, index: usize, count: usize) -> f32`: each particle starts after a stagger delay = 0.6 * index as f32 / count.max(1) as f32 and travels for 0.7 s; returns ease_out_cubic of its local t.
7. `pub fn solid_amount(elapsed: f32) -> f32`: 0 before 1.3 s, 1 after 1.8 s, linear between.
8. Components: `#[derive(Component)] pub struct LogoRoot;` `#[derive(Component)] pub struct LogoParticle { pub index: usize, pub start: Vec2, pub target: Vec2 }`. Resource `#[derive(Resource, Default)] pub struct LogoClock { pub elapsed: f32 }`.
9. `pub fn spawn_logo(mut commands: Commands)`: insert LogoClock::default(); spawn LogoRoot as a Node with position_type Absolute, left Val::Percent(50.0), top Val::Percent(38.0), width and height Val::Px(0.0), plus GlobalZIndex(110). As its children (with_children) spawn one particle per logo_targets(CELL_PX) point: Node { position_type: Absolute, width/height Val::Px(PARTICLE_PX), border: UiRect::all(Val::Px(1.0)), left/top set from start }, BorderColor::all(glow), BackgroundColor(Color::NONE), LogoParticle. glow = Color::srgb(0.75, 0.9, 1.0).
10. `pub fn animate_logo(time: Res<Time>, mut clock: ResMut<LogoClock>, mut q: Query<(&LogoParticle, &mut Node, &mut BackgroundColor)>)`: advance clock, compute count = q.iter().count() first, then per particle pos = start.lerp(target, particle_progress(...)); set node.left = Val::Px(pos.x), node.top = Val::Px(pos.y); background = glow with alpha solid_amount(clock.elapsed).
11. `pub fn despawn_logo(mut commands: Commands, q: Query<Entity, With<LogoRoot>>)` despawns each root (despawn is recursive in Bevy 0.20).
Tests: logo_targets count equals total lit bits in LOGO_WORD and is above 60; targets are centered (mean of min and max x near 0); ease_out_cubic(0)=0, (1)=1, (2)=1; particle_progress at elapsed 0 for the last particle is 0 and at 5.0 is 1 for every index; solid_amount(0.0)=0, (2.0)=1; scatter_start(3) is the same on two calls.
