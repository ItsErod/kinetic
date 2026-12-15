//! Reads the two JSON files the Godot build gate replay uses (see godot/scripts/debug/replay_mode.gd):
//! an input script (a "steps" list, godot/tests/replay/session01.json) and the result it writes (replay.json).

pub mod format;
pub mod summary;
pub mod timeline;
