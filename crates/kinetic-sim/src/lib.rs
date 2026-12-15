//! Deterministic KINETIC simulation.
//!
//! No renderer, no window, no clock source besides the fixed step. The Bevy
//! client and the headless server both drive [`Simulation::tick`].

#![deny(warnings)]

mod sim;
mod world;

pub use sim::{
    ExplosionEvent, Gauntlet, GunState, HitEvent, Locomotion, Player, PlayerInput, ShotEvent,
    SimEvents, Simulation,
};
pub use world::{Contacts, RayHit, World};

/// Fixed step. 128 Hz keeps wall and grapple collisions from tunneling.
pub const DT: f32 = 1.0 / 128.0;
/// Gravitational acceleration applied to objects in the simulation.
pub const GRAVITY: f32 = -32.0;
/// Radius of a player character used for collision detection.
pub const PLAYER_RADIUS: f32 = 0.32;
/// Half height of a standing player character.
pub const STAND_HALF_HEIGHT: f32 = 0.85;
/// Half height of a sliding player character.
pub const SLIDE_HALF_HEIGHT: f32 = 0.42;
/// Eye level of a standing player character.
pub const EYE_STAND: f32 = 1.55;
/// Eye level of a sliding player character.
pub const EYE_SLIDE: f32 = 0.62;

/// Maximum speed when sprinting.
pub const SPRINT_SPEED: f32 = 9.4;
/// Maximum speed when walking.
pub const WALK_SPEED: f32 = 4.6;
/// Acceleration rate on the ground.
pub const GROUND_ACCEL: f32 = 85.0;
/// Friction coefficient on the ground.
pub const GROUND_FRICTION: f32 = 7.2;
/// Friction scale factor during bunny hop.
pub const BHOP_FRICTION_SCALE: f32 = 0.08;
/// Acceleration rate in the air.
pub const AIR_ACCEL: f32 = 2.2;
/// Rate at which soft cap is applied.
pub const SOFT_CAP_RATE: f32 = 0.45;
/// Initial upward velocity when jumping.
pub const JUMP_SPEED: f32 = 7.8;
/// Time buffer for jump input.
pub const JUMP_BUFFER: f32 = 0.1;

/// Minimum speed required to start wall running.
pub const WALL_RUN_MIN_SPEED: f32 = 6.4;
/// Distance to detect a surface for wall running.
pub const WALL_RUN_DETECT: f32 = 0.85;
/// Time to hold onto a wall while running.
pub const WALL_RUN_HOLD: f32 = 0.62;
/// Maximum distance from the wall while running.
pub const WALL_RUN_MAX: f32 = 1.7;
/// Forward kick speed when wall kicking.
pub const WALL_KICK_FORWARD: f32 = 9.5;
/// Outward kick speed when wall kicking.
pub const WALL_KICK_OUT: f32 = 7.4;
/// Upward kick speed when wall kicking.
pub const WALL_KICK_UP: f32 = 6.5;
/// Time to relatch onto a wall after losing contact.
pub const WALL_RELATCH: f32 = 0.45;

/// Speed burst when entering a slide.
pub const SLIDE_BURST: f32 = 5.8;
/// Friction coefficient during sliding.
pub const SLIDE_FRICTION: f32 = 1.15;
/// Acceleration on slopes during sliding.
pub const SLIDE_SLOPE_ACCEL: f32 = 22.0;
/// Minimum speed to enter a slide.
pub const SLIDE_MIN_ENTER: f32 = 6.2;
/// Minimum speed to maintain a slide.
pub const SLIDE_MIN_KEEP: f32 = 3.4;
/// Maximum time allowed in a slide.
pub const SLIDE_MAX_TIME: f32 = 1.7;

/// Range of the grappling hook.
pub const GRAPPLE_RANGE: f32 = 32.0;
/// Time window for tapping the grapple button.
pub const GRAPPLE_TAP: f32 = 0.14;
/// Speed of the grappling hook zip line.
pub const GRAPPLE_ZIP_SPEED: f32 = 36.0;
/// Stopping distance for the grappling hook zip line.
pub const GRAPPLE_ZIP_STOP: f32 = 1.35;
/// Spring force of the grappling hook.
pub const GRAPPLE_SPRING: f32 = 48.0;
/// Slingshot effect multiplier for the grappling hook.
pub const GRAPPLE_SLING: f32 = 1.28;

/// Low height threshold for mantle action.
pub const MANTLE_LOW: f32 = 1.15;
/// High height threshold for mantle action.
pub const MANTLE_HIGH: f32 = 2.2;
/// Duration of the mantle animation.
pub const MANTLE_DURATION: f32 = 0.36;

#[cfg(test)]
mod tests;
