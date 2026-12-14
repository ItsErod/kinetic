id: T015
title: Sanity tests for kinetic-sim movement constants
worker: mac
status: skipped-bevy-frozen
crate: kinetic-sim
files: crates/kinetic-sim/src/lib.rs
branch: worker/mac/T015
claimed_by: mac
started_at: 2026-12-13T19:18:46-05:00
finished_at: 
duration_s: 
attempts: 1
commit:
failure:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was in-progress-mac)
---
Append a new test module named constant_tests to the END of crates/kinetic-sim/src/lib.rs with ONE kedit @@APPEND block. The file already declares mod tests; (a separate file), so use the new name constant_tests and write it inline. Do not change any existing line.

Inside: use super::*; then tests:
1. DT * 128.0 is close to 1.0 ((DT * 128.0 - 1.0).abs() < 1e-6).
2. GRAVITY < 0.0.
3. SLIDE_HALF_HEIGHT < STAND_HALF_HEIGHT and EYE_SLIDE < EYE_STAND.
4. WALK_SPEED < SPRINT_SPEED and PLAYER_RADIUS > 0.0.
These constants are defined at the top of lib.rs: DT, GRAVITY, PLAYER_RADIUS, STAND_HALF_HEIGHT, SLIDE_HALF_HEIGHT, EYE_STAND, EYE_SLIDE, SPRINT_SPEED, WALK_SPEED.
