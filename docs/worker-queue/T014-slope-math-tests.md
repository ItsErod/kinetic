id: T014
title: Unit tests for Slope height, normal and downhill
worker: mac
status: open
crate: kinetic-sim
files: crates/kinetic-sim/src/world.rs
branch: worker/mac/T014
claimed_by: mac
started_at: 2026-12-13T18:32:15-05:00
finished_at: 2026-12-13T19:14:25-05:00
duration_s: 2530
attempts: 1
commit:
failure: cargo test failed (101), log /Users/erod/kinetic-worker-logs/T014-20261213-183215.log
result: retrying after attempt 1: cargo test failed (101), log /Users/erod/kinetic-worker-logs/T014-20261213-183215.log
---
Append a new test module named slope_tests to the END of crates/kinetic-sim/src/world.rs with ONE kedit @@APPEND block. Do not change any existing code.

Inside: use super::*; and use glam::Vec3;
Build the slope with a struct literal:
    let s = Slope { x_min: -1.0, x_max: 1.0, z_min: 0.0, z_max: 10.0, y_at_z_min: 0.0, y_at_z_max: 5.0 };
Tests (compare floats with (a - b).abs() < 1e-4):
1. s.contains_xz(0.0, 5.0) is true; s.contains_xz(2.0, 5.0) is false; s.contains_xz(0.0, 11.0) is false.
2. s.height(0.0) is 0.0, s.height(10.0) is 5.0, s.height(5.0) is 2.5.
3. Height clamps: s.height(-3.0) is 0.0 and s.height(20.0) is 5.0.
4. s.normal() has y > 0.0 and length close to 1.0 (use s.normal().length()).
5. s.downhill() is close to Vec3::new(0.0, 0.0, -1.0) for this rising slope (check x, y, z separately).
