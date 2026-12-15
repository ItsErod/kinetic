id: XPT02
title: playtest-harness expand.rs: script to tick inputs
lane: xeon
dir: tools/playtest-harness
file: tools/playtest-harness/src/expand.rs
verify: cargo test --test expand
depends: XPT01
rules: tools/xeon-jobs/RULES-xeon.md
status: open
attempts: 0
maxattempts: 4
branch: xeon-jobs
---
Replace the todo!() in src/expand.rs. The doc comment above it lists every rule and tests/expand.rs is the contract; read both first.
Suggested shape: keep state held: Vec<String>, yaw, pitch (radians), prev: HashSet<String> (actions active on the previous tick) and pending marks: Vec<String>. One private fn build(held, yaw, pitch, prev) -> kinetic_sim::PlayerInput computes wish_dir (glam::Vec3, normalize only when not zero), jump, jump_pressed (active and not in prev), crouch, crouch_pressed, fire, fire_pressed, aim, reload_pressed, grapple, grapple_pressed, grapple_released (not active but in prev), walk, yaw, pitch and leaves every other field at Default. One closure or fn pushes N ticks, moving pending marks onto the first of them and refreshing prev after each tick.
Use crate::script::{seconds_to_ticks, Step, TAP_TICKS}.

Acceptance: run `cargo test --test expand` in tools/playtest-harness and it must exit 0.
