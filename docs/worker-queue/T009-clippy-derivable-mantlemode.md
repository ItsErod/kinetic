id: T009
title: Fix clippy derivable_impls on MantleMode
worker: pc
status: skipped-bevy-frozen
crate: kinetic-protocol
files: crates/kinetic-protocol/src/settings.rs
branch: worker/pc/T009
claimed_by: pc
started_at: 2026-12-13T18:21:23-05:00
finished_at: 
duration_s: 
attempts: 1
commit:
failure: ABORT:paused during tests at 20261213-180316
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was in-progress-pc)
---
cargo clippy reports "this impl can be derived" (clippy::derivable_impls) for MantleMode in crates/kinetic-protocol/src/settings.rs, and the crate denies warnings, so clippy fails.

Fix it exactly like this, in one kedit call with two blocks:
1. Replace the derive line directly above "pub enum MantleMode {" so it also derives Default: the line "#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]" that is followed by "#[serde(rename_all = "snake_case")]" and "pub enum MantleMode {" becomes "#[derive(Debug, Clone, Copy, Default, PartialEq, Eq, Serialize, Deserialize)]". Include the "pub enum MantleMode {" line in FIND so it matches once.
2. Add a line "#[default]" directly above the variant "AutoVaultLowTapHigh," (keep its doc comment above #[default] or above the variant, either is fine).
3. Delete the whole block "impl Default for MantleMode { fn default() -> Self { Self::AutoVaultLowTapHigh } }" (5 lines) by replacing it with nothing.
The default value must stay AutoVaultLowTapHigh. Then run cargo clippy -p kinetic-protocol --all-targets and make sure that error is gone.
