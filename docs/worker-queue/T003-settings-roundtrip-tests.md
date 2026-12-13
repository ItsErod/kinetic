id: T003
title: Unit tests for Settings RON round trip and defaults
worker: mac
status: open
crate: kinetic-protocol
files: crates/kinetic-protocol/src/settings.rs
branch:
claimed_by:
started_at:
finished_at:
duration_s:
attempts:
commit:
failure:
result:
---
Append a new test module named settings_tests to the END of crates/kinetic-protocol/src/settings.rs (use kedit @@APPEND). Do not change any existing code.

Inside it, use super::*; and add tests:
1. Settings::default() converted with to_ron() and parsed back with Settings::from_ron() keeps mouse_sensitivity, fov_degrees, mantle_mode, master_volume and keybinds equal to the defaults (Settings does not derive PartialEq, so compare fields one by one; Keybinds and MantleMode do derive PartialEq).
2. Parsing the minimal RON text "(mouse_sensitivity: 0.003, fov_degrees: 100.0)" succeeds, and the missing fields get their defaults: mantle_mode == MantleMode::AutoVaultLowTapHigh, show_speedometer == true, show_telemetry == false, master_volume close to 0.85, keybinds == Keybinds::default().
3. Settings::from_ron("not ron") returns Err.
4. Keybinds::default() maps left to "KeyA" and right to "KeyD".
