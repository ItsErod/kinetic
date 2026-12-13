id: T002
title: Unit tests for point_in_aabb and ray_aabb
worker: mac
status: done-awaiting-review
crate: kinetic-sim
files: crates/kinetic-sim/src/world.rs
branch: worker/mac/T002
claimed_by: mac
started_at: 2026-12-13T15:08:41-05:00
finished_at: 2026-12-13T15:12:48-05:00
duration_s: 247
attempts: 1
commit: b3b4e51
failure:
result: commit b3b4e51 on worker/mac/T002 (pushed), tests pass, clippy: 1 pre-existing errors, none new
---
Append a new test module named aabb_tests to the END of crates/kinetic-sim/src/world.rs (use kedit @@APPEND). Do not change any existing code.

Inside it: use super::*; and use glam::Vec3;
The functions are:
  pub fn point_in_aabb(point: Vec3, min: Vec3, max: Vec3) -> bool
  pub fn ray_aabb(origin: Vec3, dir: Vec3, max_t: f32, bmin: Vec3, bmax: Vec3) -> Option<(f32, Vec3)>   returns (distance, entry normal)

Use a unit box min Vec3::splat(-1.0), max Vec3::splat(1.0). Add tests:
1. point_in_aabb is true for Vec3::ZERO and for a corner Vec3::splat(1.0) (edges count as inside), false for Vec3::new(1.5, 0.0, 0.0).
2. A ray from Vec3::new(0.0, 0.0, -5.0) with dir Vec3::Z and max_t 100.0 hits at distance close to 4.0 with normal Vec3::new(0.0, 0.0, -1.0).
3. The same ray with max_t 3.0 returns None.
4. A ray from Vec3::new(5.0, 0.0, -5.0) with dir Vec3::Z misses (None).
5. A ray pointing away, origin Vec3::new(0.0, 0.0, -5.0) dir -Vec3::Z, returns None.
Compare floats with (a - b).abs() < 1e-4.
