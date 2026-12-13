id: T021
title: Doc comments for kinetic-client input.rs functions
worker: pc
status: open
crate: kinetic-client
files: crates/kinetic-client/src/input.rs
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
Add a one-line /// doc comment directly above each fn in crates/kinetic-client/src/input.rs that does not already have one. Do not change any code, behavior or key mappings, only add comment lines.

Read the file first (Get-Content crates/kinetic-client/src/input.rs) and describe each function in plain words based on what it does, for example: reads mouse and keyboard into the input latch, converts the latch into a simulation input frame, maps a key name string to a KeyCode. Use one kedit call per function with FIND being the exact fn line.
