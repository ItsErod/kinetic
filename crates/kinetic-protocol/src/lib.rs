//! Shared, serialization-friendly schemas for KINETIC.
//!
//! This crate has no renderer and no simulation. The client, the headless
//! server, and modded RON/JSON files all speak these types.

#![deny(warnings)]

pub mod map;
pub mod net;
pub mod run;
pub mod settings;
pub mod weapon;

pub use map::{
    load_map_ron, training_facility, Aabb, CheckpointDef, MapDef, PropDef, PropKind, SlopeDef,
    SolidDef, SurfaceMaterial, TargetDef, TargetKind, Vec3,
};
pub use net::{ClientMessage, PlayerInputFrame, ServerMessage};
pub use run::{GhostFrame, GhostRun, LeaderboardEntry, SplitRecord};
pub use settings::{Keybinds, MantleMode, Settings};
pub use weapon::{builtin_weapons, FireMode, WeaponDef, WeaponKind};

/// Shipped build identifier. Social services and ranked seasons land later.
pub const VERSION: &str = "0.1.0";

/// Time added to a gauntlet finish for every missed course target.
pub const MISS_PENALTY_SECONDS: f32 = 2.0;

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
