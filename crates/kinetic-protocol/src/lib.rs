//! Shared, serialization-friendly schemas for KINETIC.
//!
//! This crate has no renderer and no simulation. The client, the headless
//! server, and modded RON/JSON files all speak these types.

#![deny(warnings)]

/// Contains map-related definitions and functions.
pub mod map;
/// Handles network communication messages.
pub mod net;
/// Manages ghost runs and leaderboard entries.
pub mod run;
/// Stores user settings and keybindings.
pub mod settings;
/// Defines viewmodel feels and keyframes.
pub mod viewmodel;
/// Describes weapons and their fire modes.
pub mod weapon;

pub use map::{
    load_map_ron, training_facility, Aabb, CheckpointDef, MapDef, PropDef, PropKind, SlopeDef,
    SolidDef, SurfaceMaterial, TargetDef, TargetKind, Vec3,
};
pub use net::{ClientMessage, PlayerInputFrame, ServerMessage};
pub use run::{GhostFrame, GhostRun, LeaderboardEntry, SplitRecord};
pub use settings::{Keybinds, MantleMode, Settings};
pub use viewmodel::{builtin_feel, Keyframe, SpringDef, ViewmodelFeel, WeaponHands};
pub use weapon::{builtin_weapons, FireMode, WeaponDef, WeaponKind};

/// Shipped build identifier. Social services and ranked seasons land later.
pub const VERSION: &str = "0.1.0";

/// Time added to a gauntlet finish for every missed course target.
pub const MISS_PENALTY_SECONDS: f32 = 2.0;
