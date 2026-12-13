id: T011
title: Add match rule constants module (TDM, respawn, duel)
worker: mac
status: done-awaiting-review
crate: kinetic-protocol
files: crates/kinetic-protocol/src/lib.rs
branch: worker/mac/T011
claimed_by: mac
started_at: 2026-12-13T17:05:22-05:00
finished_at: 2026-12-13T17:44:10-05:00
duration_s: 2327
attempts: 1
commit: 9c6481c
failure: 
result: commit 9c6481c on worker/mac/T011 (pushed), tests pass, clippy: 1 pre-existing errors, none new, log /Users/erod/kinetic-worker-logs/T011-20261213-170522.log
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
