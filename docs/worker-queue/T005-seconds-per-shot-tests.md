id: T005
title: Unit tests for WeaponDef::seconds_per_shot
worker: pc
status: done-awaiting-review
crate: kinetic-protocol
files: crates/kinetic-protocol/src/weapon.rs
branch: worker/pc/T005
claimed_by: pc
started_at: 2026-12-13T14:48:14-05:00
finished_at: 2026-12-13T14:49:52-05:00
duration_s: 98
attempts: 1
commit: e678ecb
failure:
result: commit e678ecb on worker/pc/T005 (pushed from box), tests pass, clippy: 1 pre-existing errors, none new
---
Append a new test module named seconds_per_shot_tests to the END of crates/kinetic-protocol/src/weapon.rs (use kedit @@APPEND). The file already has a module named tests, so you must use the new name seconds_per_shot_tests. Do not change any existing code.

Inside it, use super::*; then get a base weapon with builtin_weapons()[0].clone() and change rounds_per_minute on the copy. Tests:
1. rounds_per_minute 600.0 gives seconds_per_shot close to 0.1.
2. rounds_per_minute 60.0 gives close to 1.0.
3. rounds_per_minute 0.0 gives exactly 1.0 (the guard value).
4. Every builtin weapon has seconds_per_shot() > 0.0 and reload_seconds > 0.0.
Compare floats with (a - b).abs() < 1e-5.
