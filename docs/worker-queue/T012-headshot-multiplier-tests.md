id: T012
title: Tests for headshot multipliers and spread data
worker: mac
status: open
crate: kinetic-protocol
files: crates/kinetic-protocol/src/weapon.rs
branch: worker/mac/T012
claimed_by: mac
started_at: 2026-12-13T17:44:46-05:00
finished_at: 2026-12-13T17:46:47-05:00
duration_s: 121
attempts: 1
commit:
failure: cargo test failed (101), log /Users/erod/kinetic-worker-logs/T012-20261213-174446.log
result: retrying after attempt 1: cargo test failed (101), log /Users/erod/kinetic-worker-logs/T012-20261213-174446.log
---
Append a new test module named weapon_balance_tests to the END of crates/kinetic-protocol/src/weapon.rs with ONE kedit @@APPEND block. The file already has a module named tests, so use the new name. Do not change any existing code.

Design rule: headshots use a small multiplier. Tests to write (use super::*; and builtin_weapons()):
1. Every weapon with kind == WeaponKind::Hitscan has headshot_multiplier > 1.0 and <= 2.5.
2. Every weapon with kind == WeaponKind::Projectile has headshot_multiplier == 1.0 (compare with (a - 1.0).abs() < 1e-6).
3. Every weapon has ads_spread_degrees <= hip_spread_degrees.
4. Every weapon has magazine > 0 and damage > 0.0.
Loop over builtin_weapons() and include the weapon id in each assert message, for example assert!(cond, "{}", w.id).
