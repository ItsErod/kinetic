id: T008
title: Doc comments for WeaponDef helpers and kind enums
worker: pc
status: done-awaiting-review
crate: kinetic-protocol
files: crates/kinetic-protocol/src/weapon.rs
branch: worker/pc/T008
claimed_by: pc
started_at: 2026-12-13T15:39:52-05:00
finished_at: 2026-12-13T15:41:39-05:00
duration_s: 107
attempts: 2
commit: 239bc57
failure:
result: commit 239bc57 on worker/pc/T008 (pushed from box), tests pass, clippy: 1 pre-existing errors, none new
---
Add /// doc comments in crates/kinetic-protocol/src/weapon.rs. Do not change any code, only add comment lines.

1. Above "pub fn from_ron(text: &str) -> Result<Self, String> {": /// Parse a weapon definition from RON text.
2. Above "pub fn seconds_per_shot(&self) -> f32 {": /// Seconds between shots at the configured rate of fire. Returns 1.0 when the rate is zero.
3. Above the enum variant "Hitscan,": /// Instant ray hit.  Above "Projectile,": /// Simulated projectile with travel time, like the impulse grenade.
4. Above "Automatic,": /// Fires while the trigger is held.  Above "Semi,": /// One shot per trigger press.
5. Above each field "pub rounds_per_minute: f32,", "pub damage: f32,", "pub magazine: u32,", "pub reserve: u32,", "pub reload_seconds: f32,": short one-line descriptions (rate of fire, damage per hit, rounds per magazine, spare rounds carried, reload time in seconds).
