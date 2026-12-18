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
pub const GRAVITY: f32 = -32.0;
pub const PLAYER_RADIUS: f32 = 0.32;
pub const STAND_HALF_HEIGHT: f32 = 0.85;
pub const SLIDE_HALF_HEIGHT: f32 = 0.42;
pub const EYE_STAND: f32 = 1.55;
pub const EYE_SLIDE: f32 = 0.62;

pub const SPRINT_SPEED: f32 = 9.4;
pub const WALK_SPEED: f32 = 4.6;
pub const GROUND_ACCEL: f32 = 85.0;
pub const GROUND_FRICTION: f32 = 7.2;
pub const BHOP_FRICTION_SCALE: f32 = 0.08;
pub const AIR_ACCEL: f32 = 2.2;
pub const SOFT_CAP_RATE: f32 = 0.45;
pub const JUMP_SPEED: f32 = 7.8;
pub const JUMP_BUFFER: f32 = 0.1;

pub const WALL_RUN_MIN_SPEED: f32 = 6.4;
pub const WALL_RUN_DETECT: f32 = 0.85;
pub const WALL_RUN_HOLD: f32 = 0.62;
pub const WALL_RUN_MAX: f32 = 1.7;
pub const WALL_KICK_FORWARD: f32 = 9.5;
pub const WALL_KICK_OUT: f32 = 7.4;
pub const WALL_KICK_UP: f32 = 6.5;
pub const WALL_RELATCH: f32 = 0.45;

pub const SLIDE_BURST: f32 = 5.8;
pub const SLIDE_FRICTION: f32 = 1.15;
pub const SLIDE_SLOPE_ACCEL: f32 = 22.0;
pub const SLIDE_MIN_ENTER: f32 = 6.2;
pub const SLIDE_MIN_KEEP: f32 = 3.4;
pub const SLIDE_MAX_TIME: f32 = 1.7;

pub const GRAPPLE_RANGE: f32 = 32.0;
pub const GRAPPLE_TAP: f32 = 0.14;
pub const GRAPPLE_ZIP_SPEED: f32 = 36.0;
pub const GRAPPLE_ZIP_STOP: f32 = 1.35;
pub const GRAPPLE_SPRING: f32 = 48.0;
pub const GRAPPLE_SLING: f32 = 1.28;

pub const MANTLE_LOW: f32 = 1.15;
pub const MANTLE_HIGH: f32 = 2.2;
pub const MANTLE_DURATION: f32 = 0.36;

#[cfg(test)]
mod tests;
