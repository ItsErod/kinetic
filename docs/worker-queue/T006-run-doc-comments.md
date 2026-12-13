id: T006
title: Doc comments for GhostFrame and SplitRecord fields
worker: pc
status: done-awaiting-review
crate: kinetic-protocol
files: crates/kinetic-protocol/src/run.rs
branch: worker/pc/T006
claimed_by: pc
started_at: 2026-12-13T15:07:18-05:00
finished_at: 2026-12-13T15:14:12-05:00
duration_s: 414
attempts: 2
commit: bad08c6
failure:
result: commit bad08c6 on worker/pc/T006 (pushed from box), tests pass, clippy: 1 pre-existing errors, none new
---
Add /// doc comments in crates/kinetic-protocol/src/run.rs. Do not change any code, only add comment lines.

1. Above "pub struct GhostFrame" (after the derive line is fine, but best is directly above the #[derive] line) add: /// One recorded sample of a ghost run, used to draw the hologram.
2. Above each GhostFrame field: t is seconds since the run started; position is world-space feet position in meters; yaw and pitch are view angles in radians; speed is horizontal speed in meters per second.
3. Above "pub struct SplitRecord" add: /// Time at which a checkpoint split was crossed.  Above its fields: id is the checkpoint id from the map; t is seconds since the run started.

Careful: "pub t: f32," appears twice in this file (GhostFrame and SplitRecord), so a FIND with only that line matches twice. Include the neighbouring line in FIND, for example "pub t: f32," together with "pub position: [f32; 3],".
