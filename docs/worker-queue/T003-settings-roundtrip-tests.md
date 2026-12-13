id: T003
title: Unit tests for Settings RON round trip and defaults
worker: mac
status: open
crate: kinetic-protocol
files: crates/kinetic-protocol/src/settings.rs
branch: worker/mac/T003
claimed_by: mac
started_at: 2026-12-13T15:58:11-05:00
finished_at: 2026-12-13T16:00:10-05:00
duration_s: 119
attempts: 1
commit:
failure: cargo test failed (101), log /Users/erod/kinetic-worker-logs/T003-20261213-155811.log
result: retrying after attempt 1: cargo test failed (101), log /Users/erod/kinetic-worker-logs/T003-20261213-155811.log
---
Append a new test module named settings_tests to the END of crates/kinetic-protocol/src/settings.rs (use kedit @@APPEND). Do not change any existing code.

Inside it, use super::*; and add tests:
1. Settings::default() converted with to_ron() and parsed back with Settings::from_ron() keeps mouse_sensitivity, fov_degrees, mantle_mode, master_volume and keybinds equal to the defaults (Settings does not derive PartialEq, so compare fields one by one; Keybinds and MantleMode do derive PartialEq).
2. Parsing the minimal RON text "(mouse_sensitivity: 0.003, fov_degrees: 100.0)" succeeds, and the missing fields get their defaults: mantle_mode == MantleMode::AutoVaultLowTapHigh, show_speedometer == true, show_telemetry == false, master_volume close to 0.85, keybinds == Keybinds::default().
3. Settings::from_ron("not ron") returns Err.
4. Keybinds::default() maps left to "KeyA" and right to "KeyD".
