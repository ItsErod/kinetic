id: T013
title: Add v2 default key constants with tests
worker: mac
status: open
crate: kinetic-protocol
files: crates/kinetic-protocol/src/settings.rs
branch: worker/mac/T013
claimed_by: mac
started_at: 2026-12-13T17:49:34-05:00
finished_at: 2026-12-13T17:51:44-05:00
duration_s: 130
attempts: 1
commit:
failure: codex made no changes (exit 0), log /Users/erod/kinetic-worker-logs/T013-20261213-174934.log
result: retrying after attempt 1: codex made no changes (exit 0), log /Users/erod/kinetic-worker-logs/T013-20261213-174934.log
---
The new control scheme is: slide/crouch C, sprint hold Shift, gadget Q, grenade G, inspect T, reload R, restart Backspace. Append these as constants (the Keybinds struct is changed later by a bigger task) to the END of crates/kinetic-protocol/src/settings.rs with ONE kedit @@APPEND block. Do not change any existing code.

Code to append (exactly this shape):

/// Default key names for the v2 control scheme. Same naming as Keybinds.
pub mod default_keys_v2 {
    pub const SLIDE: &str = "KeyC";
    pub const SPRINT_HOLD: &str = "ShiftLeft";
    pub const GADGET: &str = "KeyQ";
    pub const GRENADE: &str = "KeyG";
    pub const INSPECT: &str = "KeyT";
    pub const RELOAD: &str = "KeyR";
    pub const RESTART: &str = "Backspace";
    pub const ALL: [&str; 7] = [SLIDE, SPRINT_HOLD, GADGET, GRENADE, INSPECT, RELOAD, RESTART];
}

#[cfg(test)]
mod default_keys_v2_tests {
    use super::default_keys_v2::*;

    #[test]
    fn keys_are_unique() {
        for (i, a) in ALL.iter().enumerate() {
            for b in ALL.iter().skip(i + 1) {
                assert_ne!(a, b);
            }
        }
    }

    #[test]
    fn keys_do_not_clash_with_movement() {
        for key in ALL {
            assert!(!["KeyW", "KeyA", "KeyS", "KeyD", "Space"].contains(&key), "{}", key);
        }
    }
}
