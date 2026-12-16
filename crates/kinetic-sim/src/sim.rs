//! Fixed-timestep player, weapons, gauntlet clock, and ghost recorder.

use glam::Vec3;
use kinetic_protocol::{
    FireMode, GhostFrame, GhostRun, MantleMode, SplitRecord, TargetKind, WeaponDef, WeaponKind,
    MISS_PENALTY_SECONDS,
};

use crate::world::{move_body, point_in_aabb, Contacts, World};
use crate::{
    AIR_ACCEL, BHOP_FRICTION_SCALE, DT, EYE_SLIDE, EYE_STAND, GRAPPLE_RANGE, GRAPPLE_SLING,
    GRAPPLE_SPRING, GRAPPLE_TAP, GRAPPLE_ZIP_SPEED, GRAPPLE_ZIP_STOP, GRAVITY, GROUND_ACCEL,
    GROUND_FRICTION, JUMP_BUFFER, JUMP_SPEED, MANTLE_DURATION, MANTLE_HIGH, MANTLE_LOW,
    PLAYER_RADIUS, SLIDE_BURST, SLIDE_FRICTION, SLIDE_HALF_HEIGHT, SLIDE_MAX_TIME, SLIDE_MIN_ENTER,
    SLIDE_MIN_KEEP, SLIDE_SLOPE_ACCEL, SOFT_CAP_RATE, SPRINT_SPEED, STAND_HALF_HEIGHT, WALK_SPEED,
    WALL_KICK_FORWARD, WALL_KICK_OUT, WALL_KICK_UP, WALL_RELATCH, WALL_RUN_DETECT, WALL_RUN_HOLD,
    WALL_RUN_MAX, WALL_RUN_MIN_SPEED,
};

#[derive(Clone, Debug, Default)]
pub struct PlayerInput {
    pub wish_dir: Vec3,
    pub jump: bool,
    pub jump_pressed: bool,
    pub crouch: bool,
    pub crouch_pressed: bool,
    pub fire: bool,
    pub fire_pressed: bool,
    pub aim: bool,
    pub reload_pressed: bool,
    pub grapple: bool,
    pub grapple_pressed: bool,
    pub grapple_released: bool,
    pub restart: bool,
    pub yaw: f32,
    pub pitch: f32,
    pub weapon_slot: Option<u8>,
    pub walk: bool,
}

#[derive(Clone, Debug, PartialEq)]
pub enum Locomotion {
    Ground,
    Air,
    WallRun {
        wall_id: u32,
        normal: Vec3,
        time: f32,
    },
    Slide {
        time: f32,
    },
    GrappleZip {
        anchor: Vec3,
    },
    GrapplePendulum {
        anchor: Vec3,
        rope: f32,
    },
    Mantle {
        from: Vec3,
        to: Vec3,
        time: f32,
        duration: f32,
        speed: f32,
    },
}

impl Locomotion {
    pub fn label(&self) -> &'static str {
        match self {
            Self::Ground => "GROUND",
            Self::Air => "AIR",
            Self::WallRun { .. } => "WALL RUN",
            Self::Slide { .. } => "SLIDE",
            Self::GrappleZip { .. } => "ZIP",
            Self::GrapplePendulum { .. } => "SWING",
            Self::Mantle { .. } => "MANTLE",
        }
    }
}

#[derive(Clone, Debug)]
struct PendingGrapple {
    anchor: Vec3,
    time: f32,
    rope: f32,
}

#[derive(Clone, Debug)]
pub struct GunState {
    pub mag: u32,
    pub reserve: u32,
}

#[derive(Clone, Debug)]
struct Grenade {
    pos: Vec3,
    vel: Vec3,
    fuse: f32,
    radius: f32,
    impulse: f32,
    damage: f32,
}

#[derive(Clone, Debug, Default)]
pub struct ShotEvent {
    pub origin: Vec3,
    pub direction: Vec3,
    pub end: Vec3,
    pub weapon: usize,
    pub suppressed: bool,
    pub hitscan: bool,
}

#[derive(Clone, Debug, Default)]
pub struct HitEvent {
    pub target: usize,
    pub head: bool,
    pub killed: bool,
    pub point: Vec3,
    pub damage: f32,
}

#[derive(Clone, Debug)]
pub struct ExplosionEvent {
    pub pos: Vec3,
    pub radius: f32,
}

#[derive(Clone, Debug, Default)]
pub struct SimEvents {
    pub shots: Vec<ShotEvent>,
    pub hits: Vec<HitEvent>,
    pub explosions: Vec<ExplosionEvent>,
    pub grapple_spark: bool,
    pub slide_started: bool,
    pub wallrun_started: bool,
    pub jumped: bool,
    pub reload_started: bool,
    pub reload_finished: bool,
    pub gauntlet_started: bool,
    pub gauntlet_finished: bool,
    pub new_pb: bool,
    pub pitfall: bool,
    pub checkpoint: Option<String>,
}

#[derive(Clone, Debug)]
pub struct Gauntlet {
    pub active: bool,
    pub finished: bool,
    pub time: f32,
    pub penalties: f32,
    pub missed: u32,
    pub final_time: f32,
    pub splits: Vec<SplitRecord>,
    pub next_checkpoint: usize,
}

impl Default for Gauntlet {
    fn default() -> Self {
        Self {
            active: false,
            finished: false,
            time: 0.0,
            penalties: 0.0,
            missed: 0,
            final_time: 0.0,
            splits: Vec::new(),
            next_checkpoint: 0,
        }
    }
}

/// A simple random number generator used within the simulation.
#[derive(Clone, Debug)]
struct Rng(u32);

impl Rng {
    fn next_f32(&mut self) -> f32 {
        let mut x = self.0;
        x ^= x << 13;
        x ^= x >> 17;
        x ^= x << 5;
        self.0 = x;
        (x >> 8) as f32 / 16_777_216.0
    }
}

#[derive(Clone, Debug)]
pub struct Simulation {
    pub tick: u64,
    pub player: Player,
    pub world: World,
    pub weapons: Vec<WeaponDef>,
    pub guns: Vec<GunState>,
    pub active: usize,
    pub ads: f32,
    pub reload: f32,
    pub swap: f32,
    pub cooldown: f32,
    pub mantle_mode: MantleMode,
    pub gauntlet: Gauntlet,
    pub recording: Vec<GhostFrame>,
    pub pb: Option<GhostRun>,
    pub events: SimEvents,
    grenades: Vec<Grenade>,
    pending: Option<PendingGrapple>,
    wall_lockout: Option<(u32, f32)>,
    rng: Rng,
}

#[derive(Clone, Debug)]
pub struct Player {
    pub pos: Vec3,
    pub vel: Vec3,
    pub yaw: f32,
    pub pitch: f32,
    pub grounded: bool,
    pub locomotion: Locomotion,
    pub mantle_dip: f32,
    pub wall_normal: Vec3,
    coyote: f32,
    jump_buffer: f32,
}

impl Simulation {
    pub fn new(
        map: kinetic_protocol::MapDef,
        weapons: Vec<WeaponDef>,
        mantle_mode: MantleMode,
    ) -> Self {
        let world = World::from_map(&map);
        let guns = weapons
            .iter()
            .map(|weapon| GunState {
                mag: weapon.magazine,
                reserve: weapon.reserve,
            })
            .collect();
        let spawn = world.spawn;
        let yaw = world.spawn_yaw;
        Self {
            tick: 0,
            player: Player {
                pos: spawn,
                vel: Vec3::ZERO,
                yaw,
                pitch: 0.0,
                grounded: false,
                locomotion: Locomotion::Air,
                mantle_dip: 0.0,
                wall_normal: Vec3::ZERO,
                coyote: 0.0,
                jump_buffer: 0.0,
            },
            world,
            weapons,
            guns,
            active: 0,
            ads: 0.0,
            reload: 0.0,
            swap: 0.0,
            cooldown: 0.0,
            mantle_mode,
            gauntlet: Gauntlet::default(),
            recording: Vec::new(),
            pb: None,
            events: SimEvents::default(),
            grenades: Vec::new(),
            pending: None,
            wall_lockout: None,
            rng: Rng(0xA341_316C),
        }
    }

    pub fn tick(&mut self, input: &PlayerInput) {
        self.events = SimEvents::default();
        self.tick = self.tick.wrapping_add(1);
        self.player.yaw = input.yaw;
        self.player.pitch = input.pitch.clamp(-1.52, 1.52);
        self.decay_timers(DT);
        self.tick_grenades(DT);

        // Resets the simulation run if restart is requested.
        if input.restart {
            // Checks if gauntlet is active or finished before resetting.
            let to_gate = self.gauntlet.active || self.gauntlet.finished;
            self.reset_run(to_gate);
            return;
        }

        self.switch_weapon(input);
        if input.reload_pressed {
            self.start_reload();
        }
        self.update_ads(input.aim, DT);

        // Steps through mantle animation if in progress.
        if self.step_mantle(DT) {
            self.fire(input);
            self.update_targets(DT);
            self.update_gauntlet(DT);
            return;
        }

        self.handle_grapple(input, DT);
        self.handle_jump_slide_mantle(input);
        if !self.is_mantling() {
            self.integrate(input, DT);
        }
        self.fire(input);
        self.update_targets(DT);
        self.update_gauntlet(DT);
    }

    /// Returns the horizontal speed of the player.
    pub fn horizontal_speed(&self) -> f32 {
        horizontal(self.player.vel).length()
    }

    /// Returns the eye height of the player.
    pub fn eye_height(&self) -> f32 {
        if self.is_sliding() {
            EYE_SLIDE
        } else {
            EYE_STAND
        }
    }

    /// Calculates the spread in degrees for the active weapon.
    pub fn spread_degrees(&self) -> f32 {
        // Returns the spread in degrees for the active weapon, considering ADS state.
        let Some(weapon) = self.weapons.get(self.active) else {
            return 0.0;
        };
        if (self.is_wall_running() || self.is_sliding()) && self.ads < 0.55 {
            return 0.0;
        }
        weapon.hip_spread_degrees
            + (weapon.ads_spread_degrees - weapon.hip_spread_degrees) * self.ads
    }

    /// Returns the grapple anchor position if any.
    pub fn grapple_anchor(&self) -> Option<Vec3> {
        // Returns the grapple anchor position if any, checking pending and current locomotion states.
        if let Some(pending) = &self.pending {
            return Some(pending.anchor);
        }
        match self.player.locomotion {
            Locomotion::GrappleZip { anchor } | Locomotion::GrapplePendulum { anchor, .. } => {
                Some(anchor)
            }
            _ => None,
        }
    }

    /// Calculates the live delta time between gauntlets.
    pub fn live_delta(&self) -> Option<f32> {
        // Gets the player's body part data reference, returning None if it doesn't exist.
        let pb = self.pb.as_ref()?;
        if self.gauntlet.finished {
            return Some(self.gauntlet.final_time - pb.final_time);
        }
        if !self.gauntlet.active {
            return None;
        }
        // Calculates the time at which the player was at the current z-position based on past body part data.
        let pb_t = pb.time_at_z(self.player.pos.z)?;
        Some(self.gauntlet.time - pb_t)
    }

    /// Checks if the player is currently wall running.
    pub fn is_wall_running(&self) -> bool {
        matches!(self.player.locomotion, Locomotion::WallRun { .. })
    }

    /// Checks if the player is currently sliding.
    pub fn is_sliding(&self) -> bool {
        matches!(self.player.locomotion, Locomotion::Slide { .. })
    }

    /// Checks if the player is currently mantling.
    pub fn is_mantling(&self) -> bool {
        matches!(self.player.locomotion, Locomotion::Mantle { .. })
    }

    /// Calculates half the player's height based on stance.
    fn half_height(&self) -> f32 {
        if self.is_sliding() {
            SLIDE_HALF_HEIGHT
        } else {
            STAND_HALF_HEIGHT
        }
    }

    /// Calculates the center of the player's body.
    fn body_center(&self) -> Vec3 {
        self.player.pos + Vec3::Y * self.half_height()
    }

    /// Calculates the eye position of the player.
    fn eye_pos(&self) -> Vec3 {
        self.player.pos + Vec3::Y * self.eye_height()
    }

    /// Decays various timers by the given delta time.
    fn decay_timers(&mut self, dt: f32) {
        if let Some((_, time)) = &mut self.wall_lockout {
            *time -= dt;
            if *time <= 0.0 {
                self.wall_lockout = None;
            }
        }
        self.cooldown = (self.cooldown - dt).max(0.0);
        self.swap = (self.swap - dt).max(0.0);
        if self.reload > 0.0 {
            self.reload -= dt;
            if self.reload <= 0.0 {
                self.reload = 0.0;
                self.finish_reload();
            }
        }
        if self.player.jump_buffer > 0.0 {
            self.player.jump_buffer -= dt;
        }
    }

    /// Finishes reloading the active weapon.
    fn finish_reload(&mut self) {
        let Some(weapon) = self.weapons.get(self.active) else {
            return;
        };
        let magazine = weapon.magazine;
        let gun = &mut self.guns[self.active];
        let need = magazine.saturating_sub(gun.mag);
        let take = need.min(gun.reserve);
        gun.mag += take;
        gun.reserve -= take;
        self.events.reload_finished = true;
    }

    /// Switches to a different weapon slot if possible.
    fn switch_weapon(&mut self, input: &PlayerInput) {
        let Some(slot) = input.weapon_slot else {
            return;
        };
        let index = slot as usize;
        if index == self.active || index >= self.weapons.len() || self.swap > 0.0 {
            return;
        }
        self.active = index;
        self.reload = 0.0;
        self.swap = self.weapons[index].swap_seconds;
        self.cooldown = 0.0;
    }

    /// Updates the aim-down-sights (ADS) state.
    fn update_ads(&mut self, aim: bool, dt: f32) {
        let target = if aim { 1.0 } else { 0.0 };
        let rate = 1.0 - (-dt / 0.07).exp();
        self.ads += (target - self.ads) * rate;
    }

    /// Steps through the mantle animation process.
    fn step_mantle(&mut self, dt: f32) -> bool {
        let Locomotion::Mantle {
            from,
            to,
            time,
            duration,
            speed,
        } = self.player.locomotion
        else {
            self.player.mantle_dip = 0.0;
            return false;
        };
        let time = time + dt;
        let u = (time / duration).clamp(0.0, 1.0);
        let s = u * u * (3.0 - 2.0 * u);
        self.player.pos = from.lerp(to, s);
        self.player.vel = (to - from) / duration;
        self.player.mantle_dip = (u * std::f32::consts::PI).sin();
        self.player.grounded = false;
        if u >= 1.0 {
            self.player.pos = to;
            let forward = look_dir(self.player.yaw, 0.0);
            self.player.vel = forward * speed.max(SPRINT_SPEED * 0.85);
            self.player.vel.y = 0.0;
            self.player.locomotion = Locomotion::Air;
            self.player.mantle_dip = 0.0;
        } else {
            self.player.locomotion = Locomotion::Mantle {
                from,
                to,
                time,
                duration,
                speed,
            };
        }
        true
    }

    /// Handles grapple input and logic.
    fn handle_grapple(&mut self, input: &PlayerInput, dt: f32) {
        if input.grapple_pressed {
            if let Some(hit) = self.world.raycast(
                self.eye_pos(),
                look_dir(self.player.yaw, self.player.pitch),
                GRAPPLE_RANGE,
            ) {
                let rope = (hit.point - self.body_center()).length().max(0.75);
                self.pending = Some(PendingGrapple {
                    anchor: hit.point,
                    time: 0.0,
                    rope,
                });
                self.events.grapple_spark = true;
            }
        }

        if let Some(pending) = self.pending.as_mut() {
            if input.grapple {
                pending.time += dt;
            }
        }
        if let Some(pending) = self.pending.clone() {
            if input.grapple && pending.time >= GRAPPLE_TAP {
                self.pending = None;
                self.player.locomotion = Locomotion::GrapplePendulum {
                    anchor: pending.anchor,
                    rope: pending.rope,
                };
                self.player.grounded = false;
            } else if !input.grapple {
                self.pending = None;
                self.player.locomotion = Locomotion::GrappleZip {
                    anchor: pending.anchor,
                };
                self.player.grounded = false;
            }
        }

        if !input.grapple {
            if let Locomotion::GrapplePendulum { anchor, .. } = self.player.locomotion {
                self.slingshot(anchor);
                self.player.locomotion = Locomotion::Air;
            }
        }
    }

    /// Performs a slingshot effect from the grapple point.
    fn slingshot(&mut self, anchor: Vec3) {
        let offset = self.body_center() - anchor;
        let radial = offset.normalize_or_zero();
        if radial.length_squared() < 0.5 {
            return;
        }
        let radial_vel = self.player.vel.dot(radial);
        let tangential = self.player.vel - radial * radial_vel;
        self.player.vel = tangential * GRAPPLE_SLING + radial * radial_vel.min(0.0);
    }

    /// Handles jump, slide, and mantle actions based on input.
    fn handle_jump_slide_mantle(&mut self, input: &PlayerInput) {
        if self.is_wall_running() && input.jump_pressed {
            self.wall_kick();
            return;
        }
        let can_jump = self.player.grounded || self.player.coyote > 0.0;
        if input.jump_pressed && can_jump && !self.is_wall_running() {
            self.leave_slide();
            self.do_jump();
        } else if input.jump_pressed && !self.player.grounded {
            self.player.jump_buffer = JUMP_BUFFER;
        }

        if (input.crouch_pressed || input.crouch)
            && self.player.grounded
            && !self.is_sliding()
            && self.horizontal_speed() >= SLIDE_MIN_ENTER
        {
            self.start_slide();
        }
        self.try_mantle(input);
    }

    /// Executes a jump action for the player.
    fn do_jump(&mut self) {
        self.player.vel.y = JUMP_SPEED;
        self.player.grounded = false;
        self.player.coyote = 0.0;
        self.player.jump_buffer = 0.0;
        if !self.is_sliding() && !self.is_wall_running() {
            self.player.locomotion = Locomotion::Air;
        }
        self.events.jumped = true;
    }

    /// Starts a slide action for the player.
    fn start_slide(&mut self) {
        let dir = horizontal(self.player.vel).normalize_or_zero();
        // Checks if the player's velocity is below a threshold to prevent sliding.
        if dir.length_squared() < 0.5 {
            return;
        }
        self.player.vel += dir * SLIDE_BURST;
        self.player.locomotion = Locomotion::Slide { time: 0.0 };
        self.events.slide_started = true;
    }

    /// Leaves a slide or ground state.
    fn leave_slide(&mut self) {
        if self.is_sliding() {
            self.player.locomotion = if self.player.grounded {
                Locomotion::Ground
            } else {
                Locomotion::Air
            };
        }
    }

    /// Performs a wall kick action.
    fn wall_kick(&mut self) {
        let Locomotion::WallRun {
            wall_id, normal, ..
        } = self.player.locomotion
        else {
            // Exits function early if the player is not currently sliding.
            return;
        };
        // Calculates the tangent direction based on the current velocity and yaw.
        let tangent = wall_tangent(normal, self.player.vel, self.player.yaw);
        // Projects the player's velocity onto the tangent direction.
        let along = self.player.vel.dot(tangent).max(0.0);
        self.player.vel = tangent * (along + WALL_KICK_FORWARD) + normal * WALL_KICK_OUT;
        self.player.vel.y = WALL_KICK_UP;
        self.player.locomotion = Locomotion::Air;
        self.player.grounded = false;
        self.player.wall_normal = Vec3::ZERO;
        self.wall_lockout = Some((wall_id, WALL_RELATCH));
        self.events.jumped = true;
    }

    /// Attempts to initiate a mantle action based on player input and environment.
    fn try_mantle(&mut self, input: &PlayerInput) {
        if self.is_mantling() || self.is_wall_running() {
            return;
        }
        let forward = look_dir(self.player.yaw, 0.0);
        let moving = self.player.vel.dot(forward) > 1.2 || input.wish_dir.dot(forward) > 0.25;
        if !moving && !input.jump_pressed {
            return;
        }
        for height in [0.45_f32, 0.85, 1.25, 1.65] {
            let origin = self.player.pos + Vec3::Y * height + forward * 0.15;
            let Some(hit) = self.world.raycast(origin, forward, 0.9) else {
                continue;
            };
            // Skips further checks if the raycast did not hit a solid object.
            let Some(index) = hit.solid else { continue };
            let solid = &self.world.solids[index];
            let rise = solid.max.y - self.player.pos.y;
            // Ensures the height difference between the player and the hit point is within a mantleable range.
            if !(0.4..=MANTLE_HIGH).contains(&rise) {
                continue;
            }
            // Prevents mantling when approaching from an angle that's too shallow.
            if hit.normal.dot(forward) > -0.2 {
                continue;
            }
            let low = rise <= MANTLE_LOW;
            let allowed = match self.mantle_mode {
                MantleMode::FullAuto => true,
                MantleMode::TapJumpOnly => input.jump_pressed,
                MantleMode::AutoVaultLowTapHigh => low || input.jump_pressed,
            };
            // Checks if the mantle action is allowed based on the current mantle mode and input state.
            if !allowed {
                continue;
            }
            let mut landing = Vec3::new(
                (hit.point.x + forward.x * (PLAYER_RADIUS + 0.2))
                    .clamp(solid.min.x + 0.05, solid.max.x - 0.05),
                solid.max.y + 0.02,
                (hit.point.z + forward.z * (PLAYER_RADIUS + 0.2))
                    .clamp(solid.min.z + 0.05, solid.max.z - 0.05),
            );
            // Step past a thin lip so the exit point is on top, not on the face.
            if (landing.x - hit.point.x).abs() < 0.05 && (landing.z - hit.point.z).abs() < 0.05 {
                landing += forward * 0.35;
                landing.x = landing.x.clamp(solid.min.x + 0.05, solid.max.x - 0.05);
                landing.z = landing.z.clamp(solid.min.z + 0.05, solid.max.z - 0.05);
            }
            if self.world.overlaps(landing, STAND_HALF_HEIGHT) {
                continue;
            }
            let speed = self.horizontal_speed();
            self.player.locomotion = Locomotion::Mantle {
                from: self.player.pos,
                to: landing,
                time: 0.0,
                duration: MANTLE_DURATION,
                speed,
            };
            self.player.grounded = false;
            return;
        }
    }

    /// Integrates physics forces over time for different locomotion states.
    fn integrate(&mut self, input: &PlayerInput, dt: f32) {
        match self.player.locomotion.clone() {
            Locomotion::WallRun {
                wall_id,
                normal,
                time,
            } => {
                if !input.jump {
                    self.end_wall_run(wall_id, 0.12);
                } else {
                    self.wall_forces(normal, time, dt);
                }
            }
            Locomotion::GrappleZip { anchor } => self.zip_forces(anchor),
            Locomotion::GrapplePendulum { anchor, rope } => self.pendulum_forces(anchor, rope, dt),
            Locomotion::Slide { time } => self.slide_forces(input, time, dt),
            Locomotion::Mantle { .. } => {}
            Locomotion::Ground | Locomotion::Air => {
                if self.player.grounded {
                    self.ground_forces(input, dt);
                } else {
                    self.air_forces(input, dt);
                }
            }
        }

        if self.is_mantling() {
            return;
        }
        let half = self.half_height();
        let contacts = move_body(
            &mut self.player.pos,
            &mut self.player.vel,
            dt,
            half,
            &self.world,
        );
        self.apply_contacts(input, contacts, dt);
    }

    /// Applies ground-specific forces like friction and acceleration.
    fn ground_forces(&mut self, input: &PlayerInput, dt: f32) {
        let wish_speed = if input.walk { WALK_SPEED } else { SPRINT_SPEED };
        let buffered = input.jump || self.player.jump_buffer > 0.0;
        let friction = if buffered {
            GROUND_FRICTION * BHOP_FRICTION_SCALE
        } else {
            GROUND_FRICTION
        };
        let mut planar = horizontal(self.player.vel);
        let speed = planar.length();
        if speed > 1.0e-4 {
            let kept = (speed - speed * friction * dt).max(0.0) / speed;
            planar *= kept;
        }
        let wish = horizontal(input.wish_dir);
        if wish.length_squared() > 1.0e-4 {
            let dir = wish.normalize();
            let along = planar.dot(dir);
            if along < wish_speed {
                let add =
                    (GROUND_ACCEL * accel_scale(planar.length()) * dt).min(wish_speed - along);
                planar += dir * add;
            }
        }
        self.player.vel.x = planar.x;
        self.player.vel.z = planar.z;
    }

    /// Applies air-specific forces including gravity and horizontal acceleration.
    fn air_forces(&mut self, input: &PlayerInput, dt: f32) {
        self.player.vel.y += GRAVITY * dt;
        let wish = horizontal(input.wish_dir);
        if wish.length_squared() > 1.0e-4 {
            let dir = wish.normalize();
            let add = AIR_ACCEL * accel_scale(self.horizontal_speed()) * dt;
            self.player.vel.x += dir.x * add;
            self.player.vel.z += dir.z * add;
        }
    }

    /// Handles sliding physics, including friction and slope-based boosts.
    fn slide_forces(&mut self, _input: &PlayerInput, time: f32, dt: f32) {
        let mut planar = horizontal(self.player.vel);
        let speed = planar.length();
        if speed > 1.0e-4 {
            let kept = (speed - speed * SLIDE_FRICTION * dt).max(0.0) / speed;
            planar *= kept;
        }
        if let Some(slope) = self.world.slope_under(self.player.pos) {
            let height = slope.height(self.player.pos.z);
            let down = slope.downhill();
            // Boost only while travel already points downhill so an uphill ramp
            // does not reverse a fast slide.
            if (self.player.pos.y - height).abs() < 0.8 && planar.dot(down) > 0.0 {
                planar += down * SLIDE_SLOPE_ACCEL * dt;
            }
        }
        self.player.vel.x = planar.x;
        self.player.vel.z = planar.z;
        if !self.player.grounded {
            self.player.vel.y += GRAVITY * dt;
        }
        self.player.locomotion = Locomotion::Slide { time: time + dt };
    }

    /// Applies forces specific to wall running, including vertical control.
    fn wall_forces(&mut self, normal: Vec3, time: f32, dt: f32) {
        let tangent = wall_tangent(normal, self.player.vel, self.player.yaw);
        let speed = horizontal(self.player.vel).length().max(WALL_RUN_MIN_SPEED);
        let mut vel = tangent * speed - normal * 0.45;
        if time < WALL_RUN_HOLD {
            let hold = 1.0 - time / WALL_RUN_HOLD;
            vel.y = 0.45 * hold;
        } else {
            vel.y = self.player.vel.y + GRAVITY * 0.55 * dt;
        }
        self.player.vel = vel;
        self.player.wall_normal = normal;
        let time = time + dt;
        if time > WALL_RUN_MAX {
            self.end_wall_run(self.wall_id().unwrap_or(0), 0.12);
        } else {
            self.player.locomotion = Locomotion::WallRun {
                wall_id: self.wall_id().unwrap_or(0),
                normal,
                time,
            };
        }
    }

    /// Manages zip line forces, moving the player towards the anchor point.
    fn zip_forces(&mut self, anchor: Vec3) {
        let to = anchor - self.body_center();
        let dist = to.length();
        if dist < GRAPPLE_ZIP_STOP {
            self.player.locomotion = Locomotion::Air;
            return;
        }
        self.player.vel = to.normalize() * GRAPPLE_ZIP_SPEED;
    }

    /// Handles pendulum-like forces in grappling, simulating rope behavior.
    fn pendulum_forces(&mut self, anchor: Vec3, rope: f32, dt: f32) {
        self.player.vel.y += GRAVITY * dt;
        let center = self.body_center();
        let offset = center - anchor;
        let dist = offset.length();
        if dist > rope && dist > 0.001 {
            let radial = offset / dist;
            let outward = self.player.vel.dot(radial);
            if outward > 0.0 {
                self.player.vel -= radial * outward;
            }
            let stretch = dist - rope;
            self.player.vel -= radial * stretch * GRAPPLE_SPRING;
            let corrected = anchor + radial * rope;
            self.player.pos = corrected - Vec3::Y * self.half_height();
        }
        let _ = dt;
    }

    /// Applies contact results from collision detection, updating grounded status.
    fn apply_contacts(&mut self, input: &PlayerInput, contacts: Contacts, dt: f32) {
        let was_grounded = self.player.grounded;
        self.player.grounded = contacts.grounded;
        if contacts.grounded {
            self.player.coyote = 0.08;
            if !was_grounded && self.player.jump_buffer > 0.0 && !self.is_wall_running() {
                self.do_jump();
            }
        } else {
            self.player.coyote = (self.player.coyote - dt).max(0.0);
        }

        match self.player.locomotion.clone() {
            Locomotion::WallRun { wall_id, .. } => {
                if let Some(hit) = self.probe_wall() {
                    if hit.id != wall_id || self.horizontal_speed() < WALL_RUN_MIN_SPEED * 0.75 {
                        self.end_wall_run(wall_id, 0.12);
                    } else if let Locomotion::WallRun { time, .. } = self.player.locomotion {
                        self.player.locomotion = Locomotion::WallRun {
                            wall_id,
                            normal: hit.normal,
                            time,
                        };
                        self.player.wall_normal = hit.normal;
                    }
                } else {
                    self.end_wall_run(wall_id, 0.12);
                }
            }
            Locomotion::Slide { time } => {
                let on_slope = contacts.on_slope;
                let too_slow = self.horizontal_speed() < SLIDE_MIN_KEEP;
                let timed_out = !on_slope && time > SLIDE_MAX_TIME;
                // Checks conditions to transition out of slide state.
                if too_slow || timed_out || (!input.crouch && time > 0.45 && !on_slope) {
                    self.player.locomotion = if self.player.grounded {
                        Locomotion::Ground
                    } else {
                        Locomotion::Air
                    };
                }
            }
            Locomotion::GrappleZip { .. }
            | Locomotion::GrapplePendulum { .. }
            | Locomotion::Mantle { .. } => {}
            Locomotion::Ground | Locomotion::Air => {
                if self.player.grounded {
                    self.player.locomotion = Locomotion::Ground;
                    self.try_enter_wall_run(input);
                } else {
                    self.player.locomotion = Locomotion::Air;
                    self.try_enter_wall_run(input);
                }
            }
        }
        if !self.is_wall_running() {
            self.player.wall_normal = Vec3::ZERO;
        }
    }

    /// Attempts to initiate wall running based on player input and conditions.
    fn try_enter_wall_run(&mut self, input: &PlayerInput) {
        if !input.jump || self.player.grounded || self.is_wall_running() {
            return;
        }
        // Checks if horizontal speed is below minimum for wall running.
        if self.horizontal_speed() < WALL_RUN_MIN_SPEED {
            return;
        }
        // Excludes certain locomotion states from wall running.
        if matches!(
            self.player.locomotion,
            Locomotion::GrappleZip { .. }
                | Locomotion::GrapplePendulum { .. }
                | Locomotion::Mantle { .. }
        ) {
            return;
        }
        // Probes environment for potential wall surfaces.
        let Some(hit) = self.probe_wall() else {
            return;
        };
        // Checks if the detected wall is locked out.
        if self.wall_locked(hit.id) {
            return;
        }
        self.player.locomotion = Locomotion::WallRun {
            wall_id: hit.id,
            normal: hit.normal,
            time: 0.0,
        };
        self.player.wall_normal = hit.normal;
        self.player.grounded = false;
        self.wall_lockout = None;
        self.events.wallrun_started = true;
    }

    /// Ends the current wall run state and optionally locks out further attempts.
    fn end_wall_run(&mut self, wall_id: u32, lock: f32) {
        self.player.locomotion = Locomotion::Air;
        self.player.wall_normal = Vec3::ZERO;
        if lock > 0.0 {
            self.wall_lockout = Some((wall_id, lock));
        }
    }

    /// Checks if a specific wall is currently locked out from interaction.
    fn wall_locked(&self, id: u32) -> bool {
        self.wall_lockout
            .map(|(locked, time)| locked == id && time > 0.0)
            .unwrap_or(false)
    }

    /// Retrieves the ID of the wall the player is currently wall running against, if any.
    fn wall_id(&self) -> Option<u32> {
        match self.player.locomotion {
            Locomotion::WallRun { wall_id, .. } => Some(wall_id),
            _ => None,
        }
    }

    /// Probes the environment to detect nearby walls for potential wall running.
    fn probe_wall(&self) -> Option<WallProbe> {
        // Calculates travel direction based on player velocity.
        let travel = horizontal(self.player.vel);
        let forward = if travel.length_squared() > 0.04 {
            travel.normalize()
        } else {
            look_dir(self.player.yaw, 0.0)
        };
        // Calculates right direction perpendicular to forward.
        let right = Vec3::Y.cross(forward).normalize_or_zero();
        // Ensures right direction has sufficient length.
        if right.length_squared() < 0.5 {
            return None;
        }
        let origin = self.body_center();
        let dirs = [
            right,
            -right,
            (right + forward * 0.45).normalize(),
            (-right + forward * 0.45).normalize(),
        ];
        let mut best: Option<WallProbe> = None;
        for dir in dirs {
            if let Some(hit) = self.world.raycast(origin, dir, WALL_RUN_DETECT) {
                if hit.normal.y.abs() > 0.35 {
                    continue;
                }
                let Some(solid) = hit.solid else { continue };
                if best
                    .as_ref()
                    .map(|probe| hit.distance < probe.distance)
                    .unwrap_or(true)
                {
                    best = Some(WallProbe {
                        id: solid as u32,
                        normal: hit.normal,
                        distance: hit.distance,
                    });
                }
            }
        }
        best
    }

    /// Handles the firing logic for weapons based on player input and weapon properties.
    fn fire(&mut self, input: &PlayerInput) {
        if self.reload > 0.0 || self.swap > 0.0 || self.weapons.is_empty() {
            return;
        }
        let index = self.active;
        let mode = self.weapons[index].fire_mode;
        let trigger = match mode {
            FireMode::Automatic => input.fire || input.fire_pressed,
            FireMode::Semi => input.fire_pressed,
        };
        if !trigger || self.cooldown > 0.0 {
            return;
        }
        if self.guns[index].mag == 0 {
            self.start_reload();
            return;
        }
        let kind = self.weapons[index].kind;
        let interval = self.weapons[index].seconds_per_shot();
        self.guns[index].mag -= 1;
        self.cooldown = interval;
        match kind {
            WeaponKind::Hitscan => self.fire_hitscan(index),
            WeaponKind::Projectile => self.fire_grenade(index),
        }
        if self.guns[index].mag == 0 {
            self.start_reload();
        }
    }

    /// Starts the reload process for the active weapon if conditions are met.
    fn start_reload(&mut self) {
        if self.reload > 0.0 || self.weapons.is_empty() {
            return;
        }
        let weapon = &self.weapons[self.active];
        let gun = &self.guns[self.active];
        if gun.mag >= weapon.magazine || gun.reserve == 0 {
            return;
        }
        self.reload = weapon.reload_seconds;
        self.events.reload_started = true;
    }

    fn fire_hitscan(&mut self, index: usize) {
        let origin = self.eye_pos();
        let mut direction = look_dir(self.player.yaw, self.player.pitch);
        let spread = self.spread_degrees();
        if spread > 0.01 {
            direction = deviate(direction, spread, &mut self.rng);
        }
        let range = self.weapons[index].range;
        let hit = self.world.raycast_shot(origin, direction, range);
        let end = hit
            .as_ref()
            .map(|hit| hit.point)
            .unwrap_or(origin + direction * range.min(80.0));
        if let Some(hit) = hit.as_ref() {
            if let Some(target) = hit.target {
                self.damage_target(target, index, hit.head, hit.point);
            }
        }
        self.events.shots.push(ShotEvent {
            origin,
            direction,
            end,
            weapon: index,
            suppressed: self.weapons[index].suppressed,
            hitscan: true,
        });
    }

    /// Launches a projectile (grenade) from the player's position with initial velocity.
    fn fire_grenade(&mut self, index: usize) {
        let origin = self.eye_pos();
        let direction = look_dir(self.player.yaw, self.player.pitch);
        let weapon = &self.weapons[index];
        self.grenades.push(Grenade {
            pos: origin + direction * 0.35,
            vel: direction * weapon.projectile_speed + self.player.vel * 0.35,
            fuse: weapon.fuse_seconds,
            radius: weapon.blast_radius,
            impulse: weapon.blast_impulse,
            damage: weapon.damage,
        });
        self.events.shots.push(ShotEvent {
            origin,
            direction,
            end: origin + direction * 2.0,
            weapon: index,
            suppressed: false,
            hitscan: false,
        });
    }

    /// Applies damage to a target entity based on hit location and weapon type.
    fn damage_target(&mut self, index: usize, weapon: usize, head: bool, point: Vec3) {
        let mut damage = self.weapons[weapon].damage;
        if head {
            damage *= self.weapons[weapon].headshot_multiplier;
        }
        self.apply_target_damage(index, damage, head, point);
    }

    /// Applies actual damage to a target entity and handles kill events.
    fn apply_target_damage(&mut self, index: usize, damage: f32, head: bool, point: Vec3) {
        let target = &mut self.world.targets[index];
        if target.hit || target.hp <= 0.0 {
            return;
        }
        target.hp -= damage;
        let killed = target.hp <= 0.0;
        if killed {
            target.hp = 0.0;
            target.hit = true;
            if target.respawn_seconds > 0.0 {
                target.respawn_in = target.respawn_seconds;
            }
        }
        self.events.hits.push(HitEvent {
            target: index,
            head,
            killed,
            point,
            damage,
        });
    }

    /// Updates the positions and states of all active grenades over time.
    fn tick_grenades(&mut self, dt: f32) {
        let mut i = 0;
        while i < self.grenades.len() {
            self.grenades[i].fuse -= dt;
            self.grenades[i].vel.y += GRAVITY * 0.85 * dt;
            let start = self.grenades[i].pos;
            let delta = self.grenades[i].vel * dt;
            let dist = delta.length();
            if dist > 1.0e-4 {
                let dir = delta / dist;
                if let Some(hit) = self.world.raycast(start, dir, dist) {
                    self.grenades[i].pos = hit.point + hit.normal * 0.05;
                    if hit.normal.y > 0.55 {
                        // Floor impacts stick so a cooked throw at your feet
                        // stays in blast radius long enough to boost.
                        self.grenades[i].vel = Vec3::ZERO;
                    } else {
                        let into = self.grenades[i].vel.dot(hit.normal);
                        if into < 0.0 {
                            self.grenades[i].vel -= hit.normal * into * 1.25;
                        }
                        self.grenades[i].vel *= 0.45;
                        if self.grenades[i].vel.length() < 2.0 {
                            self.grenades[i].vel = Vec3::ZERO;
                        }
                    }
                } else {
                    self.grenades[i].pos = start + delta;
                }
            }
            // Checks if the grenade's fuse has run out.
            if self.grenades[i].fuse <= 0.0 {
                // Removes the exploded grenade from the list.
                let grenade = self.grenades.remove(i);
                self.explode(grenade);
            } else {
                i += 1;
            }
        }
    }

    /// Handles the explosion effects and damage application when a grenade detonates.
    fn explode(&mut self, grenade: Grenade) {
        // Calculates the center of the player's body.
        let center = self.body_center();
        // Computes the offset between grenade and player.
        let offset = center - grenade.pos;
        // Determines the distance to the grenade.
        let dist = offset.length();
        // Checks if the player is within the explosion radius.
        if dist < grenade.radius.max(0.1) {
            let falloff = 1.0 - dist / grenade.radius.max(0.1);
            // Normalizes direction vector unless very close to avoid division by zero.
            let dir = if dist > 0.05 { offset / dist } else { Vec3::Y };
            self.player.vel += dir * grenade.impulse * falloff;
            self.player.grounded = false;
            // Changes locomotion state if not wall running or mantling.
            if !self.is_wall_running() && !self.is_mantling() {
                self.player.locomotion = Locomotion::Air;
            }
        }
        for index in 0..self.world.targets.len() {
            let body =
                (self.world.targets[index].body_min + self.world.targets[index].body_max) * 0.5;
            let dist = body.distance(grenade.pos);
            if dist < grenade.radius {
                let falloff = 1.0 - dist / grenade.radius.max(0.1);
                self.apply_target_damage(index, grenade.damage * falloff, false, body);
            }
        }
        self.events.explosions.push(ExplosionEvent {
            pos: grenade.pos,
            radius: grenade.radius,
        });
    }

    /// Updates the state of all targets in the game world.
    fn update_targets(&mut self, dt: f32) {
        let player = self.player.pos;
        let speed = self.horizontal_speed();
        for target in &mut self.world.targets {
            if target.respawn_in > 0.0 {
                target.respawn_in -= dt;
                if target.respawn_in <= 0.0 {
                    target.respawn_in = 0.0;
                    target.hp = target.max_hp;
                    target.hit = false;
                }
            }
            if target.kind == TargetKind::Popup && !target.armed && !target.hit {
                let center = (target.body_min + target.body_max) * 0.5;
                let dist = Vec3::new(player.x - center.x, 0.0, player.z - center.z).length();
                let speed_arm = target.trigger_speed > 0.0
                    && speed >= target.trigger_speed
                    && dist < target.trigger_radius * 1.15;
                if dist < target.trigger_radius || speed_arm {
                    target.armed = true;
                }
            }
            if target.armed {
                target.popup = (target.popup + dt / 0.16).min(1.0);
            }
        }
    }

    /// Manages the gauntlet mode gameplay, including player movement recording and checkpoint handling.
    fn update_gauntlet(&mut self, dt: f32) {
        let center = self.player.pos + Vec3::Y * 0.9;
        if self.in_volume(center, self.pit_volumes()) {
            self.events.pitfall = true;
            self.player.pos = self.recovery_spawn();
            self.player.vel = Vec3::ZERO;
            self.player.locomotion = Locomotion::Air;
            self.player.grounded = false;
            self.pending = None;
            return;
        }
        if !self.gauntlet.active
            && !self.gauntlet.finished
            && point_in_aabb(center, self.world.launch_min, self.world.launch_max)
        {
            self.gauntlet.active = true;
            self.gauntlet.time = 0.0;
            self.recording.clear();
            self.events.gauntlet_started = true;
        }
        if !self.gauntlet.active {
            return;
        }
        self.gauntlet.time += dt;
        while let Some(cp) = self.world.checkpoints.get(self.gauntlet.next_checkpoint) {
            if point_in_aabb(center, cp.min, cp.max) {
                self.gauntlet.splits.push(SplitRecord {
                    id: cp.id.clone(),
                    t: self.gauntlet.time,
                });
                self.events.checkpoint = Some(cp.id.clone());
                self.gauntlet.next_checkpoint += 1;
            } else {
                break;
            }
        }
        self.recording.push(GhostFrame {
            t: self.gauntlet.time,
            position: self.player.pos.to_array(),
            yaw: self.player.yaw,
            pitch: self.player.pitch,
            speed: self.horizontal_speed(),
        });
        if point_in_aabb(center, self.world.finish_min, self.world.finish_max) {
            self.finish_gauntlet();
        }
    }

    /// Finalizes the gauntlet run, calculating penalties and updating personal best records.
    fn finish_gauntlet(&mut self) {
        let missed = self
            .world
            .targets
            .iter()
            .filter(|target| target.counts_as_miss())
            .count() as u32;
        let penalties = missed as f32 * MISS_PENALTY_SECONDS;
        let raw = self.gauntlet.time;
        let final_time = raw + penalties;
        self.gauntlet.missed = missed;
        self.gauntlet.penalties = penalties;
        self.gauntlet.final_time = final_time;
        self.gauntlet.active = false;
        self.gauntlet.finished = true;
        let ghost = GhostRun {
            map_id: self.world.map_id.clone(),
            final_time,
            raw_time: raw,
            penalties,
            missed_targets: missed,
            splits: self.gauntlet.splits.clone(),
            frames: self.recording.clone(),
        };
        let better = self
            .pb
            .as_ref()
            .map(|pb| final_time < pb.final_time)
            .unwrap_or(true);
        if better {
            self.pb = Some(ghost);
            self.events.new_pb = true;
        }
        self.events.gauntlet_finished = true;
    }

    /// Returns a list of pitfall volumes for collision detection.
    fn pit_volumes(&self) -> Vec<(Vec3, Vec3)> {
        self.world.pitfalls.clone()
    }

    /// Checks if a point is within any of the given volumes.
    fn in_volume(&self, point: Vec3, volumes: Vec<(Vec3, Vec3)>) -> bool {
        volumes
            .iter()
            .any(|(min, max)| point_in_aabb(point, *min, *max))
    }

    /// Determines the recovery spawn position based on checkpoints.
    fn recovery_spawn(&self) -> Vec3 {
        let mut spawn = self.world.gate_spawn;
        for (index, checkpoint) in self.world.checkpoints.iter().enumerate() {
            if index < self.gauntlet.next_checkpoint {
                spawn = checkpoint.spawn;
            }
        }
        spawn
    }

    /// Resets the game state, optionally sending the player back to the gate.
    pub fn reset_run(&mut self, to_gate: bool) {
        self.gauntlet = Gauntlet::default();
        self.recording.clear();
        self.pending = None;
        self.grenades.clear();
        self.wall_lockout = None;
        self.reload = 0.0;
        self.swap = 0.0;
        self.cooldown = 0.0;
        self.player.vel = Vec3::ZERO;
        self.player.grounded = false;
        self.player.locomotion = Locomotion::Air;
        self.player.mantle_dip = 0.0;
        self.player.wall_normal = Vec3::ZERO;
        for (gun, weapon) in self.guns.iter_mut().zip(self.weapons.iter()) {
            gun.mag = weapon.magazine;
            gun.reserve = weapon.reserve;
        }
        for target in &mut self.world.targets {
            if target.respawn_seconds > 0.0 {
                continue;
            }
            target.hp = target.max_hp;
            target.hit = false;
            target.respawn_in = 0.0;
            target.armed = target.kind == TargetKind::Static;
            target.popup = if target.armed { 1.0 } else { 0.0 };
        }
        if to_gate {
            self.player.pos = self.world.gate_spawn;
            self.player.yaw = self.world.gate_yaw;
            self.gauntlet.active = true;
            self.events.gauntlet_started = true;
        } else {
            self.player.pos = self.world.spawn;
            self.player.yaw = self.world.spawn_yaw;
        }
    }
}

/// Represents a wall probe with an ID, normal vector, and distance.
struct WallProbe {
    id: u32,
    normal: Vec3,
    distance: f32,
}

/// Calculates the look direction from yaw and pitch angles.
fn look_dir(yaw: f32, pitch: f32) -> Vec3 {
    let cp = pitch.cos();
    Vec3::new(yaw.sin() * cp, pitch.sin(), yaw.cos() * cp)
}

/// Extracts the horizontal component of a 3D vector.
fn horizontal(v: Vec3) -> Vec3 {
    Vec3::new(v.x, 0.0, v.z)
}

/// Scales acceleration based on speed.
fn accel_scale(speed: f32) -> f32 {
    if speed <= SPRINT_SPEED {
        1.0
    } else {
        1.0 / (1.0 + (speed - SPRINT_SPEED) * SOFT_CAP_RATE)
    }
}

fn wall_tangent(normal: Vec3, vel: Vec3, yaw: f32) -> Vec3 {
    let mut tangent = normal.cross(Vec3::Y);
    if tangent.length_squared() < 1.0e-6 {
        tangent = look_dir(yaw, 0.0);
    }
    tangent = tangent.normalize();
    let travel = horizontal(vel);
    let reference = if travel.length_squared() > 0.25 {
        travel
    } else {
        look_dir(yaw, 0.0)
    };
    if tangent.dot(reference) < 0.0 {
        tangent = -tangent;
    }
    tangent
}

fn deviate(dir: Vec3, degrees: f32, rng: &mut Rng) -> Vec3 {
    let rad = degrees.to_radians();
    let angle = rng.next_f32() * std::f32::consts::TAU;
    let spread = rng.next_f32() * rad;
    let helper = if dir.y.abs() > 0.92 { Vec3::Z } else { Vec3::Y };
    let right = dir.cross(helper).normalize();
    let up = right.cross(dir).normalize();
    (dir * spread.cos() + (right * angle.cos() + up * angle.sin()) * spread.sin()).normalize()
}
