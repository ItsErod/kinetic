//! Static course geometry, raycasts, and kinematic collision.
//!
//! The player is a vertical capsule approximated by an AABB. Motion is
//! sub-stepped so a grapple zip cannot tunnel through a wall.

use glam::Vec3;
use kinetic_protocol::{MapDef, TargetKind};

use crate::PLAYER_RADIUS;

#[derive(Clone, Debug)]
pub struct Solid {
    pub min: Vec3,
    pub max: Vec3,
}

#[derive(Clone, Debug)]
pub struct Slope {
    pub x_min: f32,
    pub x_max: f32,
    pub z_min: f32,
    pub z_max: f32,
    pub y_at_z_min: f32,
    pub y_at_z_max: f32,
}

impl Slope {
    /// Checks if the given xz coordinates are within the slope's bounds.
    pub fn contains_xz(&self, x: f32, z: f32) -> bool {
        x >= self.x_min && x <= self.x_max && z >= self.z_min && z <= self.z_max
    }

    /// Calculates the height of the slope at a given z coordinate.
    pub fn height(&self, z: f32) -> f32 {
        // Ensures span is never zero to avoid division by zero error.
        let span = (self.z_max - self.z_min).max(0.001);
        let t = ((z - self.z_min) / span).clamp(0.0, 1.0);
        self.y_at_z_min + (self.y_at_z_max - self.y_at_z_min) * t
    }

    /// Horizontal downhill direction (Y is zero).
    pub fn downhill(&self) -> Vec3 {
        let dz = self.z_max - self.z_min;
        let dy = self.y_at_z_max - self.y_at_z_min;
        // Height falls as Z increases when dy is negative, so downhill points +Z.
        let dir = Vec3::new(0.0, 0.0, -dy.signum() * dz.abs());
        // Checks if calculated direction vector is effectively zero.
        if dir.length_squared() < 1.0e-8 {
            Vec3::ZERO
        } else {
            dir.normalize()
        }
    }

    /// Represents a target with various attributes including health and position.
    pub fn normal(&self) -> Vec3 {
        let dz = self.z_max - self.z_min;
        let dy = self.y_at_z_max - self.y_at_z_min;
        Vec3::new(0.0, dz, -dy).normalize_or_zero()
    }
}

#[derive(Clone, Debug)]
pub struct Target {
    pub id: String,
    pub kind: TargetKind,
    pub body_min: Vec3,
    pub body_max: Vec3,
    pub head_min: Vec3,
    pub head_max: Vec3,
    pub hp: f32,
    pub max_hp: f32,
    pub hit: bool,
    pub armed: bool,
    pub required: bool,
    pub trigger_radius: f32,
    pub trigger_speed: f32,
    pub respawn_seconds: f32,
    pub respawn_in: f32,
    /// 0 hidden, 1 fully risen. Pop-ups animate in the client.
    pub popup: f32,
}

impl Target {
    /// Determines if the target counts as a miss based on hit status and kind.
    pub fn counts_as_miss(&self) -> bool {
        if self.hit {
            return false;
        }
        match self.kind {
            TargetKind::Static => self.required,
            TargetKind::Popup => self.armed || self.required,
        }
    }
}

#[derive(Clone, Debug)]
pub struct Checkpoint {
    pub id: String,
    pub min: Vec3,
    pub max: Vec3,
    pub spawn: Vec3,
}

#[derive(Clone, Debug)]
pub struct World {
    pub solids: Vec<Solid>,
    pub slopes: Vec<Slope>,
    pub targets: Vec<Target>,
    pub pitfalls: Vec<(Vec3, Vec3)>,
    pub checkpoints: Vec<Checkpoint>,
    pub launch_min: Vec3,
    pub launch_max: Vec3,
    pub finish_min: Vec3,
    pub finish_max: Vec3,
    pub spawn: Vec3,
    pub spawn_yaw: f32,
    pub gate_spawn: Vec3,
    pub gate_yaw: f32,
    pub map_id: String,
}

impl World {
    /// Creates a World instance from a MapDef definition.
    pub fn from_map(map: &MapDef) -> Self {
        let v = |p: kinetic_protocol::Vec3| Vec3::new(p.x, p.y, p.z);
        Self {
            solids: map
                .solids
                .iter()
                .map(|solid| Solid {
                    min: v(solid.min),
                    max: v(solid.max),
                })
                .collect(),
            slopes: map
                .slopes
                .iter()
                .map(|slope| Slope {
                    x_min: slope.x_min,
                    x_max: slope.x_max,
                    z_min: slope.z_min,
                    z_max: slope.z_max,
                    y_at_z_min: slope.y_at_z_min,
                    y_at_z_max: slope.y_at_z_max,
                })
                .collect(),
            targets: map
                .targets
                .iter()
                .map(|target| {
                    let armed = target.kind == TargetKind::Static;
                    Target {
                        id: target.id.clone(),
                        kind: target.kind,
                        body_min: v(target.body_min),
                        body_max: v(target.body_max),
                        head_min: v(target.head_min),
                        head_max: v(target.head_max),
                        hp: target.hp,
                        max_hp: target.hp,
                        hit: false,
                        armed,
                        required: target.required,
                        trigger_radius: target.trigger_radius,
                        trigger_speed: target.trigger_speed,
                        respawn_seconds: target.respawn_seconds,
                        respawn_in: 0.0,
                        popup: if armed { 1.0 } else { 0.0 },
                    }
                })
                .collect(),
            pitfalls: map
                .pitfalls
                .iter()
                .map(|pit| (v(pit.min), v(pit.max)))
                .collect(),
            checkpoints: map
                .checkpoints
                .iter()
                .map(|cp| Checkpoint {
                    id: cp.id.clone(),
                    min: v(cp.min),
                    max: v(cp.max),
                    spawn: v(cp.spawn),
                })
                .collect(),
            launch_min: v(map.launch_gate.min),
            launch_max: v(map.launch_gate.max),
            finish_min: v(map.finish.min),
            finish_max: v(map.finish.max),
            spawn: v(map.spawn),
            spawn_yaw: map.spawn_yaw,
            gate_spawn: v(map.gate_spawn),
            gate_yaw: map.gate_yaw,
            map_id: map.id.clone(),
        }
    }

    /// Performs a raycast against solid objects in the world.
    pub fn raycast(&self, origin: Vec3, dir: Vec3, max_t: f32) -> Option<RayHit> {
        let mut best: Option<RayHit> = None;
        for (index, solid) in self.solids.iter().enumerate() {
            if let Some((distance, normal)) = ray_aabb(origin, dir, max_t, solid.min, solid.max) {
                if best
                    .as_ref()
                    .map(|hit| distance < hit.distance)
                    .unwrap_or(true)
                {
                    best = Some(RayHit {
                        distance,
                        point: origin + dir * distance,
                        normal,
                        solid: Some(index),
                        target: None,
                        head: false,
                    });
                }
            }
        }
        best
    }

    /// Hitscan against targets and solids. A nearer wall blocks the target.
    pub fn raycast_shot(&self, origin: Vec3, dir: Vec3, max_t: f32) -> Option<RayHit> {
        let mut best = self.raycast(origin, dir, max_t);
        for (index, target) in self.targets.iter().enumerate() {
            if target.hit || target.hp <= 0.0 {
                continue;
            }
            if target.kind == TargetKind::Popup && target.popup < 0.65 {
                continue;
            }
            if let Some((distance, normal)) =
                ray_aabb(origin, dir, max_t, target.head_min, target.head_max)
            {
                if best
                    .as_ref()
                    .map(|hit| distance < hit.distance)
                    .unwrap_or(true)
                {
                    best = Some(RayHit {
                        distance,
                        point: origin + dir * distance,
                        normal,
                        solid: None,
                        target: Some(index),
                        head: true,
                    });
                }
            }
            if let Some((distance, normal)) =
                ray_aabb(origin, dir, max_t, target.body_min, target.body_max)
            {
                if best
                    .as_ref()
                    .map(|hit| distance < hit.distance)
                    .unwrap_or(true)
                {
                    best = Some(RayHit {
                        distance,
                        point: origin + dir * distance,
                        normal,
                        solid: None,
                        target: Some(index),
                        head: false,
                    });
                }
            }
        }
        best
    }

    /// Finds the highest slope under a given position.
    pub fn slope_under(&self, pos: Vec3) -> Option<&Slope> {
        let mut best: Option<&Slope> = None;
        // Tracks the highest height found among slopes.
        let mut best_h = f32::MIN;
        for slope in &self.slopes {
            if !slope.contains_xz(pos.x, pos.z) {
                continue;
            }
            let height = slope.height(pos.z);
            if height >= best_h {
                best_h = height;
                best = Some(slope);
            }
        }
        best
    }

    /// Checks if a point overlaps with any solid objects in the world.
    pub fn overlaps(&self, feet: Vec3, half_h: f32) -> bool {
        let center = feet + Vec3::new(0.0, half_h, 0.0);
        // Adjusts center point to account for player radius.
        let half = Vec3::new(PLAYER_RADIUS, half_h, PLAYER_RADIUS);
        for solid in &self.solids {
            let emin = solid.min - half;
            let emax = solid.max + half;
            if point_in_aabb(center, emin, emax) {
                return true;
            }
        }
        false
    }
}

/// Represents a ray hit with distance, point, normal, and target information.
#[derive(Clone, Debug)]
pub struct RayHit {
    pub distance: f32,
    pub point: Vec3,
    pub normal: Vec3,
    pub solid: Option<usize>,
    pub target: Option<usize>,
    pub head: bool,
}

/// Holds contact information for collision resolution.
#[derive(Clone, Debug)]
pub struct Contacts {
    pub grounded: bool,
    pub ground_normal: Vec3,
    pub downhill: Vec3,
    pub on_slope: bool,
    pub wall_id: Option<u32>,
    pub wall_normal: Vec3,
}

impl Default for Contacts {
    fn default() -> Self {
        Self {
            grounded: false,
            ground_normal: Vec3::Y,
            downhill: Vec3::ZERO,
            on_slope: false,
            wall_id: None,
            wall_normal: Vec3::ZERO,
        }
    }
}

/// Moves a body through the world and resolves collisions.
pub fn move_body(pos: &mut Vec3, vel: &mut Vec3, dt: f32, half_h: f32, world: &World) -> Contacts {
    let mut contacts = Contacts::default();
    // Calculates number of sub-steps for movement.
    let steps = ((vel.length() * dt) / 0.12).ceil().clamp(1.0, 8.0) as u32;
    // Determines time interval for each sub-step.
    let sub = dt / steps as f32;
    for _ in 0..steps {
        *pos += *vel * sub;
        resolve_slope(pos, vel, half_h, world, &mut contacts);
        resolve_solids(pos, vel, half_h, world, &mut contacts);
    }
    if !contacts.grounded {
        snap_ground(pos, vel, half_h, world, &mut contacts);
    }
    contacts
}

/// Resolves slope interactions during movement.
fn resolve_slope(
    pos: &mut Vec3,
    vel: &mut Vec3,
    _half_h: f32,
    world: &World,
    contacts: &mut Contacts,
) {
    // Initializes variable to track best slope hit.
    let mut best: Option<(f32, Vec3, Vec3)> = None;
    for slope in &world.slopes {
        if !slope.contains_xz(pos.x, pos.z) {
            continue;
        }
        let height = slope.height(pos.z);
        if let Some((best_h, _, _)) = best {
            // Skips current slope if height is not better than the best found so far.
            if height <= best_h {
                continue;
            }
        }
        best = Some((height, slope.normal(), slope.downhill()));
    }
    let Some((height, normal, downhill)) = best else {
        return;
    };
    let above = pos.y - height;
    // Snap when the feet are on or slightly under the deck and not launching.
    if above < 0.45 && above > -0.8 && vel.y <= 1.5 {
        // Further checks if player is moving slowly or below deck level.
        if vel.y <= 0.15 || above < 0.08 {
            pos.y = height;
            let into = vel.dot(normal);
            if into < 0.0 {
                *vel -= normal * into;
            }
            contacts.grounded = true;
            contacts.ground_normal = normal;
            contacts.downhill = downhill;
            contacts.on_slope = true;
        }
    }
}

/// Handles solid object collisions during movement.
fn resolve_solids(
    pos: &mut Vec3,
    vel: &mut Vec3,
    half_h: f32,
    world: &World,
    contacts: &mut Contacts,
) {
    // Defines half-extents for collision detection.
    let half = Vec3::new(PLAYER_RADIUS, half_h, PLAYER_RADIUS);
    // Limits iterations to prevent infinite loops in tight spaces.
    for _ in 0..4 {
        let mut pushed = false;
        for (index, solid) in world.solids.iter().enumerate() {
            // Calculates center point considering player's height.
            let center = *pos + Vec3::new(0.0, half_h, 0.0);
            let emin = solid.min - half;
            let emax = solid.max + half;
            if !point_in_aabb(center, emin, emax) {
                continue;
            }
            // Positive distances to each face, paired with the push that exits.
            let candidates = [
                (center.x - emin.x, Vec3::new(-1.0, 0.0, 0.0)),
                (emax.x - center.x, Vec3::X),
                (center.y - emin.y, Vec3::new(0.0, -1.0, 0.0)),
                (emax.y - center.y, Vec3::Y),
                (center.z - emin.z, Vec3::new(0.0, 0.0, -1.0)),
                (emax.z - center.z, Vec3::Z),
            ];
            let mut best: Option<(f32, Vec3)> = None;
            for (distance, normal) in candidates {
                if distance < 0.0 {
                    continue;
                }
                if best.map(|(best_d, _)| distance < best_d).unwrap_or(true) {
                    best = Some((distance, normal));
                }
            }
            let Some((distance, normal)) = best else {
                continue;
            };
            // A ramp already owns the floor contact. Ignore a shallow upward
            // push so the deck and the slope do not fight at the seam.
            if contacts.on_slope && normal.y > 0.5 && distance < 0.35 {
                continue;
            }
            *pos += normal * (distance + 0.0008);
            let into = vel.dot(normal);
            if into < 0.0 {
                *vel -= normal * into;
            }
            if normal.y > 0.5 {
                contacts.grounded = true;
                contacts.ground_normal = normal;
                if vel.y < 0.0 {
                    vel.y = 0.0;
                }
            } else if normal.y < -0.5 {
                if vel.y > 0.0 {
                    vel.y = 0.0;
                }
            } else {
                contacts.wall_id = Some(index as u32);
                contacts.wall_normal = normal;
            }
            pushed = true;
        }
        if !pushed {
            break;
        }
    }
}

/// Attempts to snap the player to the ground after falling.
fn snap_ground(
    pos: &mut Vec3,
    vel: &mut Vec3,
    half_h: f32,
    world: &World,
    contacts: &mut Contacts,
) {
    if vel.y > 0.2 {
        return;
    }
    let probe = 0.12;
    let mut dropped = *pos;
    dropped.y -= probe;
    let mut trial_vel = Vec3::new(0.0, -1.0, 0.0);
    let mut trial_contacts = Contacts::default();
    resolve_slope(
        &mut dropped,
        &mut trial_vel,
        half_h,
        world,
        &mut trial_contacts,
    );
    resolve_solids(
        &mut dropped,
        &mut trial_vel,
        half_h,
        world,
        &mut trial_contacts,
    );
    if trial_contacts.grounded && (pos.y - dropped.y) <= probe + 0.02 && dropped.y <= pos.y {
        *pos = dropped;
        if vel.y < 0.0 {
            vel.y = 0.0;
        }
        contacts.grounded = true;
        contacts.ground_normal = trial_contacts.ground_normal;
        contacts.downhill = trial_contacts.downhill;
        contacts.on_slope = trial_contacts.on_slope;
        if contacts.wall_id.is_none() {
            contacts.wall_id = trial_contacts.wall_id;
            contacts.wall_normal = trial_contacts.wall_normal;
        }
    }
}

/// Checks if a point is inside an axis-aligned bounding box (AABB).
pub fn point_in_aabb(point: Vec3, min: Vec3, max: Vec3) -> bool {
    point.x >= min.x
        && point.x <= max.x
        && point.y >= min.y
        && point.y <= max.y
        && point.z >= min.z
        && point.z <= max.z
}

/// Calculates intersection of a ray with an AABB.
pub fn ray_aabb(
    origin: Vec3,
    dir: Vec3,
    max_t: f32,
    bmin: Vec3,
    bmax: Vec3,
) -> Option<(f32, Vec3)> {
    let mut t_enter = 0.0_f32;
    let mut t_exit = max_t;
    let mut normal = Vec3::ZERO;
    for axis in 0..3 {
        let o = origin[axis];
        let d = dir[axis];
        let min_p = bmin[axis];
        let max_p = bmax[axis];
        if d.abs() < 1.0e-8 {
            if o < min_p || o > max_p {
                return None;
            }
            continue;
        }
        let inv = 1.0 / d;
        let mut t1 = (min_p - o) * inv;
        let mut t2 = (max_p - o) * inv;
        let mut enter_sign = -1.0;
        if t1 > t2 {
            std::mem::swap(&mut t1, &mut t2);
            enter_sign = 1.0;
        }
        if t1 > t_enter {
            t_enter = t1;
            normal = Vec3::ZERO;
            normal[axis] = enter_sign;
        }
        if t2 < t_exit {
            t_exit = t2;
        }
        if t_enter > t_exit {
            return None;
        }
    }
    if t_enter < 0.0 || t_enter > max_t {
        return None;
    }
    Some((t_enter, normal))
}
