id: T017
title: Doc comments for kinetic-client persist.rs functions
worker: pc
status: skipped-bevy-frozen
crate: kinetic-client
files: crates/kinetic-client/src/persist.rs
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
Add a one-line /// doc comment directly above each public function in crates/kinetic-client/src/persist.rs that does not already have one. Do not change any code, only add comment lines.

Functions and meaning:
- asset_root: folder the game loads assets from.
- save_dir: per-user folder for settings and ghost runs.
- load_settings: read settings from the save folder, falling back to defaults.
- save_settings: write settings to the save folder.
- ghost_path: file path of the saved ghost for a map id.
- load_ghost: load the personal best ghost for a map, if any.
- save_ghost: save a ghost run as the personal best for its map.
- load_weapons: load weapon definitions, preferring files under assets over the built-in ones.
- weapon_stamps: modification times of the weapon files, used for hot reload.
- load_map: load the training facility map.
- boot_sim: build everything the client needs to start a run.
Use one kedit call per function, FIND being the exact "pub fn ..." line.
