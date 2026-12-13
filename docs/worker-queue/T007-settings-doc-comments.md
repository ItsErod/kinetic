id: T007
title: Doc comments for Settings fields and RON helpers
worker: pc
status: done-awaiting-review
crate: kinetic-protocol
files: crates/kinetic-protocol/src/settings.rs
branch: worker/pc/T007
claimed_by: pc
started_at: 2026-12-13T15:14:42-05:00
finished_at: 2026-12-13T15:21:30-05:00
duration_s: 408
attempts: 2
commit: 1377e3c
failure:
result: commit 1377e3c on worker/pc/T007 (pushed from box), tests pass, clippy: 1 pre-existing errors, none new
---
Add /// doc comments in crates/kinetic-protocol/src/settings.rs. Do not change any code, only add comment lines.

1. Above "pub struct Settings" (directly above its #[derive] line): /// Player settings stored in the local RON settings file.
2. Above each Settings field: mouse_sensitivity is radians of view rotation per mouse count; fov_degrees is the vertical field of view in degrees; mantle_mode is how ledges are climbed; show_speedometer shows the speed readout; show_telemetry shows the F3 debug panel; master_volume is overall volume from 0.0 to 1.0; keybinds are the key bindings.
3. Above "pub fn from_ron": /// Parse settings from RON text. Missing optional fields use their defaults.
4. Above "pub fn to_ron": /// Serialize settings to pretty RON for the settings file.

Note "pub struct Settings" and "pub struct Keybinds" are different; match the right one.
