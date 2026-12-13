id: T004
title: Doc comments for PlayerInputFrame fields
worker: mac
status: done-awaiting-review
crate: kinetic-protocol
files: crates/kinetic-protocol/src/net.rs
branch: worker/mac/T004
claimed_by: mac
started_at: 2026-12-13T16:25:00-05:00
finished_at: 2026-12-13T17:01:25-05:00
duration_s: 2186
attempts: 2
commit: b81ecf4
failure: 
result: commit b81ecf4 on worker/mac/T004 (pushed), tests pass, clippy: 1 pre-existing errors, none new, log /Users/erod/kinetic-worker-logs/T004-20261213-162459.log
---
Add a one-line /// doc comment above each field of the PlayerInputFrame struct in crates/kinetic-protocol/src/net.rs. Do not change any code, only add comment lines.

Meaning of the fields: tick is the fixed simulation tick number; wish_x, wish_y, wish_z are the camera-relative world-space movement wish components; yaw and pitch are view angles in radians; jump, crouch, fire, grapple are held states; jump_pressed, crouch_pressed, fire_pressed, grapple_pressed are true only on the tick the button went down; grapple_released is true on the tick the grapple button went up; aim is aim-down-sights held; reload is the reload request; weapon_slot is Some(slot) when the player asked to switch weapons this tick.

Use one kedit call with several FIND/REPLACE blocks, or several kedit calls. Each FIND must match exactly once (for example include the field line itself, like "pub tick: u64,").
