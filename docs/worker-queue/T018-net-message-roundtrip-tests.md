id: T018
title: JSON round trip tests for Ping, Pong, Hello and Snapshot
worker: pc
status: skipped-bevy-frozen
crate: kinetic-protocol
files: crates/kinetic-protocol/src/net.rs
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
Append a new test module named message_roundtrip_tests to the END of crates/kinetic-protocol/src/net.rs with ONE kedit @@APPEND block. The file already has a module named tests, so use the new name. Do not change any existing code.

Inside: use super::*; and use serde_json (already a dev dependency). For each value: let json = serde_json::to_string(&value).unwrap(); parse it back with serde_json::from_str and assert_eq! with the original.
Values:
1. ClientMessage::Ping { nonce: 42 }
2. ClientMessage::Hello { name: "runner".to_string(), version: crate::VERSION.to_string() }
3. ServerMessage::Pong { nonce: 42 }
4. ServerMessage::Snapshot { tick: 9, players: Vec::new() }
