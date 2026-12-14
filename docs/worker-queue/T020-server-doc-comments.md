id: T020
title: Doc comments for kinetic-server main.rs
worker: pc
status: skipped-bevy-frozen
crate: kinetic-server
files: crates/kinetic-server/src/main.rs
branch:
claimed_by:
started_at:
finished_at:
duration_s:
attempts:
commit:
failure:
result: skipped 2026-12-13, Bevy frozen, KINETIC moved to Godot (was open)
---
Add /// doc comments in crates/kinetic-server/src/main.rs. Do not change any code, only add comment lines.

1. Directly above "fn main() {": /// Headless dedicated server entry point. Boots the simulation without a window.
2. Directly above "fn boot_and_step(count: u32) -> Boot {": /// Boot the simulation and advance it by count fixed ticks. Used by main and the tests.
3. If there is a struct named Boot without a doc comment, add above it: /// Everything the headless server owns after boot.
Read the file first so each FIND matches exactly once.
