id: T011
title: Add match rule constants module (TDM, respawn, duel)
worker: mac
status: open
crate: kinetic-protocol
files: crates/kinetic-protocol/src/lib.rs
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
Append a small rules module to the END of crates/kinetic-protocol/src/lib.rs with ONE kedit @@APPEND block. Do not change any existing line.

Code to append (exactly this shape):

/// Match rule constants agreed in the design answers.
pub mod rules {
    /// Team deathmatch length in seconds (10 minutes).
    pub const TDM_MATCH_SECONDS: f32 = 600.0;
    /// Delay before a player respawns, in seconds.
    pub const RESPAWN_SECONDS: f32 = 3.0;
    /// A duel is won by the first player to win this many rounds.
    pub const DUEL_ROUNDS_TO_WIN: u32 = 5;
    /// Dedicated server simulation rate in ticks per second.
    pub const SERVER_TICK_HZ: u32 = 128;
}

#[cfg(test)]
mod rules_tests {
    use super::rules::*;

    #[test]
    fn tdm_is_ten_minutes() {
        assert!((TDM_MATCH_SECONDS - 600.0).abs() < 1e-6);
    }

    #[test]
    fn respawn_and_duel_values() {
        assert!((RESPAWN_SECONDS - 3.0).abs() < 1e-6);
        assert_eq!(DUEL_ROUNDS_TO_WIN, 5);
        assert_eq!(SERVER_TICK_HZ, 128);
    }
}
