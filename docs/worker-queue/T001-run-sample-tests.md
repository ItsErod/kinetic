id: T001
title: Unit tests for GhostRun::sample and time_at_z
worker: mac
status: failed
crate: kinetic-protocol
files: crates/kinetic-protocol/src/run.rs
branch: worker/mac/T001
claimed_by: mac
started_at: 2026-12-13T15:49:10-05:00
finished_at: 2026-12-13T15:57:32-05:00
duration_s: 502
attempts: 2
commit:
failure: cargo test failed (101), log /Users/erod/kinetic-worker-logs/T001-20261213-154910.log
result: cargo test failed (101), log /Users/erod/kinetic-worker-logs/T001-20261213-154910.log
---
Append a new test module named ghost_run_tests to the END of crates/kinetic-protocol/src/run.rs (use kedit @@APPEND). Do not change any existing code.

Inside it, use super::*; and add a small helper that builds a GhostRun with map_id "test", zero times and penalties, no splits, and the frames you pass in. GhostFrame fields are t, position ([f32; 3]), yaw, pitch, speed.

Add these tests:
1. sample on a run with no frames returns None.
2. With frames at t=1.0 (position z=0.0) and t=3.0 (position z=10.0): sample(0.0) returns the first frame's position, sample(5.0) returns the last frame's position.
3. Same frames: sample(2.0) gives position z close to 5.0 and speed halfway between the two frame speeds (compare floats with (a - b).abs() < 1e-4).
4. time_at_z(4.0) returns Some(3.0) for those frames, time_at_z(-1.0) returns Some(1.0), and time_at_z on an empty run returns None.
