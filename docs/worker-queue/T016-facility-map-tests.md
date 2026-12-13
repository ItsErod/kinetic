id: T016
title: Validation tests for the training facility map
worker: pc
status: open
crate: kinetic-protocol
files: crates/kinetic-protocol/src/map.rs
branch: worker/pc/T016
claimed_by: pc
started_at: 2026-12-13T18:29:49-05:00
finished_at: 2026-12-13T18:30:13-05:00
duration_s: 24
attempts: 1
commit:
failure: codex made no changes (exit 0), log C:\Users\ethan\kinetic-refs\worker-logs\T016-20261213-182949.log
result: retrying after attempt 1: codex made no changes (exit 0), log C:\Users\ethan\kinetic-refs\worker-logs\T016-20261213-182949.log
---
Append a new test module named facility_tests to the END of crates/kinetic-protocol/src/map.rs with ONE kedit @@APPEND block. The file already has a module named tests, so use the new name. Do not change any existing code.

Inside: use super::*; let map = training_facility(); then tests:
1. map.checkpoints is not empty.
2. Checkpoint ids are unique: collect map.checkpoints ids into a std::collections::HashSet<String> and compare its len() to map.checkpoints.len().
3. For every checkpoint, min.x <= max.x, min.y <= max.y and min.z <= max.z (CheckpointDef has fields id, min, max, spawn; Vec3 has fields x, y, z).
4. map.id is not empty and map.display_name does not contain the character '\u{2014}'.
