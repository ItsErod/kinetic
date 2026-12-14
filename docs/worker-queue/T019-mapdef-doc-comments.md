id: T019
title: Doc comments for MapDef and CheckpointDef fields
worker: pc
status: skipped-bevy-frozen
crate: kinetic-protocol
files: crates/kinetic-protocol/src/map.rs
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
Add /// doc comments in crates/kinetic-protocol/src/map.rs. Do not change any code, only add comment lines. Some MapDef fields already have comments; skip those.

1. Above "pub struct CheckpointDef {" (directly above its #[derive] line): /// Trigger volume that records a split and becomes the respawn point.
2. CheckpointDef fields: id is the split id shown on the HUD; min and max are the trigger box corners in meters; spawn is where the runner respawns after this checkpoint.
3. Above "pub struct MapDef {" (directly above its #[derive] line): /// A complete course: geometry, targets, checkpoints and dressing.
4. MapDef fields without comments: id is the stable map id used for save files; display_name is the name shown in menus; spawn and spawn_yaw are the first spawn point and facing; solids, slopes, targets, pitfalls, checkpoints, props are the course contents; launch_gate starts the timer; finish stops it.
Careful: "pub id: String," appears in several structs, so include the next line in every FIND to make it unique.
