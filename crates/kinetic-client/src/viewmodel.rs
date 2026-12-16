//! Procedural first-person rig, data driven from viewmodel_feel.ron.
//!
//! Every motion layer is a spring, a damped blend or a keyframe track, so the
//! result is framerate independent and can be tuned while the game runs.
//!
//! Hierarchy: PlayerRig > ViewmodelRoot (body motion: sway, bob, recoil,
//! impacts, locomotion poses, switch) > WeaponPivot (reload and inspect) >
//! weapons. The rigged arms hang off ViewmodelRoot > ArmsAnchor and reach the
//! weapon with a two bone IK solve, so a spinning inspect never spins the arms.
//!
//! Guns are built from primitives with optic, muzzle, underbarrel, and magazine
//! sockets so the v0.2.0 gunsmith has somewhere to hang parts.

use std::f32::consts::TAU;
use std::time::SystemTime;

use bevy::camera::visibility::{NoFrustumCulling, RenderLayers};
use bevy::light::NotShadowCaster;
use bevy::math::Affine3A;
use bevy::prelude::*;
use kinetic_protocol::viewmodel::PoseDef;
use kinetic_protocol::{ViewmodelFeel, WeaponDef};
use kinetic_sim::Locomotion;

use crate::anim::{
    blend, damp, deg3, ease_in_cubic, ease_in_out_sine, ease_out_back, euler, figure_eight, hash01,
    landing_strength, sample, smoothstep, two_bone_elbow, Pose, Spring3,
};
use crate::input::Latch;
use crate::surface::Surfaces;
use crate::world::VIEW_LAYER;
use crate::Game;

const DIGITS: [[bool; 7]; 10] = [
    [true, true, true, false, true, true, true],
    [false, false, true, false, false, true, false],
    [true, false, true, true, true, false, true],
    [true, false, true, true, false, true, true],
    [false, true, true, true, false, true, false],
    [true, true, false, true, false, true, true],
    [true, true, false, true, true, true, true],
    [true, false, true, false, false, true, false],
    [true, true, true, true, true, true, true],
    [true, true, true, true, false, true, true],
];

#[derive(Component)]
pub struct PlayerRig;

/// Marks the world camera entity.
#[derive(Component)]
pub struct WorldCamera;

#[derive(Component)]
pub struct ViewmodelRoot;

/// Carries reload and inspect motion for the held weapon.
#[derive(Component)]
pub struct WeaponPivot;

/// Parent of the rigged arms GLB.
#[derive(Component)]
pub struct ArmsAnchor;

#[derive(Component)]
pub(crate) struct WeaponView {
    index: usize,
}

/// The magazine socket of one weapon, animated during reloads.
#[derive(Component)]
pub(crate) struct MagMount {
    pub index: usize,
    pub base: Vec3,
}

#[derive(Component)]
pub(crate) struct AmmoSeg {
    digit: u8,
    bit: u8,
}

#[derive(Component, Clone, Copy)]
pub enum Socket {
    Muzzle,
    Optic,
    Underbarrel,
    Magazine,
}

#[derive(Resource)]
pub struct Feel {
    pub cfg: ViewmodelFeel,
    pub stamp: Option<SystemTime>,
    pub mouse: Vec2,
    pub since_shot: f32,
    /// Visual review only: holds the inspect at this normalized time.
    pub review_inspect: Option<f32>,
    /// Right and left wrist targets in ViewmodelRoot space, for the arms IK.
    pub hand_right: Vec3,
    pub hand_left: Vec3,
    /// Weapon pivot rotation in ViewmodelRoot space, so the wrists follow it.
    pub pivot_rot: Quat,
    /// ViewmodelRoot transform in camera space this frame.
    pub root_tf: Transform,
    pub left_on_gun: f32,
    sway_pos: Spring3,
    sway_rot: Spring3,
    recoil_pos: Spring3,
    recoil_rot: Spring3,
    impact_pos: Spring3,
    impact_rot: Spring3,
    camera_kick: Spring3,
    camera_shake: Spring3,
    bob_phase: f32,
    bob_weight: f32,
    eye: f32,
    roll: f32,
    fov_kick: f32,
    sprint: f32,
    slide: f32,
    wall: f32,
    wall_side: f32,
    grapple: f32,
    mantle: f32,
    cant: f32,
    inertia: f32,
    time: f32,
    was_grounded: bool,
    max_fall: f32,
    shown: usize,
    last_active: usize,
    swap_from: usize,
    swap_total: f32,
    inspect: Option<f32>,
    inspect_weight: f32,
    inspect_pose: Pose,
    rack_done: bool,
    seed: u32,
}

impl Feel {
    /// Creates a new instance of Feel with default values.
    pub fn new(cfg: ViewmodelFeel, stamp: Option<SystemTime>, active: usize) -> Self {
        Self {
            cfg,
            stamp,
            mouse: Vec2::ZERO,
            since_shot: 10.0,
            review_inspect: None,
            hand_right: Vec3::ZERO,
            hand_left: Vec3::ZERO,
            pivot_rot: Quat::IDENTITY,
            root_tf: Transform::IDENTITY,
            left_on_gun: 1.0,
            sway_pos: Spring3::default(),
            sway_rot: Spring3::default(),
            recoil_pos: Spring3::default(),
            recoil_rot: Spring3::default(),
            impact_pos: Spring3::default(),
            impact_rot: Spring3::default(),
            camera_kick: Spring3::default(),
            camera_shake: Spring3::default(),
            bob_phase: 0.0,
            bob_weight: 0.0,
            eye: kinetic_sim::EYE_STAND,
            roll: 0.0,
            fov_kick: 0.0,
            sprint: 0.0,
            slide: 0.0,
            wall: 0.0,
            wall_side: 0.0,
            grapple: 0.0,
            mantle: 0.0,
            cant: 0.0,
            inertia: 0.0,
            time: 0.0,
            was_grounded: true,
            max_fall: 0.0,
            shown: active,
            last_active: active,
            swap_from: active,
            swap_total: 0.0,
            inspect: None,
            inspect_weight: 0.0,
            inspect_pose: Pose::default(),
            rack_done: false,
            seed: 0x2545_F491,
        }
    }
}

#[allow(clippy::too_many_arguments)]
pub fn spawn(
    mut commands: Commands,
    game: Res<Game>,
    assets: Res<AssetServer>,
    mut meshes: ResMut<Assets<Mesh>>,
    mut materials: ResMut<Assets<StandardMaterial>>,
    mut images: ResMut<Assets<Image>>,
    surfaces: Res<Surfaces>,
) {
    // Loads viewmodel feel configuration from assets.
    let cfg = crate::persist::load_feel(&game.asset_root);
    let stamp = crate::persist::feel_stamp(&game.asset_root);
    // Copies surface materials for use in rendering.
    let surfaces = surfaces.forward_copy(&mut materials);
    let world_camera = commands
        .spawn((
            WorldCamera,
            Camera3d::default(),
            Camera {
                order: 0,
                clear_color: ClearColorConfig::Custom(Color::srgb(0.22, 0.20, 0.17)),
                ..default()
            },
            Projection::from(PerspectiveProjection {
                fov: game.settings.fov_degrees.to_radians(),
                ..default()
            }),
            Transform::default(),
        ))
        .id();
    let view_camera = commands
        .spawn((
            Camera3d::default(),
            Camera {
                order: 1,
                clear_color: ClearColorConfig::None,
                ..default()
            },
            Projection::from(PerspectiveProjection {
                fov: 70.0_f32.to_radians(),
                near: 0.02,
                ..default()
            }),
            RenderLayers::layer(VIEW_LAYER),
            Transform::default(),
        ))
        .id();
    crate::atmosphere::camera(&mut commands, world_camera, &mut images, true);
    crate::atmosphere::camera(&mut commands, view_camera, &mut images, false);
    crate::atmosphere::hdri(&mut commands, world_camera, &mut images, &game.asset_root);
    let view_root = commands
        .spawn((
            ViewmodelRoot,
            Transform::from_translation(Vec3::from_array(cfg.base)),
            Visibility::default(),
            RenderLayers::layer(VIEW_LAYER),
        ))
        .id();
    // Spawns the pivot entity for weapon motions.
    let pivot = commands
        .spawn((
            WeaponPivot,
            Transform::default(),
            Visibility::default(),
            RenderLayers::layer(VIEW_LAYER),
        ))
        .id();
    commands.entity(view_root).add_child(pivot);

    // Determines if the arms model should be loaded.
    let arms_path = game.asset_root.join(&cfg.arms.model);
    let mut arms_entity = None;
    if cfg.arms.enabled && arms_path.is_file() {
        let arms = commands
            .spawn((
                ArmsAnchor,
                arms_transform(&cfg),
                Visibility::default(),
                WorldAssetRoot(
                    assets.load(GltfAssetLabel::Scene(0).from_asset(cfg.arms.model.clone())),
                ),
            ))
            .id();
        arms_entity = Some(arms);
    }

    let rig = commands
        .spawn((
            PlayerRig,
            Transform::from_translation(game.sim.player.pos + Vec3::Y * 1.55),
            Visibility::default(),
        ))
        .id();
    commands.entity(rig).add_child(world_camera);
    commands.entity(rig).add_child(view_camera);
    commands.entity(rig).add_child(view_root);
    if let Some(arms) = arms_entity {
        commands.entity(rig).add_child(arms);
    }

    // Creates a horizontal mesh for display purposes.
    let horiz = meshes.add(Cuboid::new(0.014, 0.0025, 0.0025));
    // Creates a vertical mesh for display purposes.
    let vert = meshes.add(Cuboid::new(0.0025, 0.012, 0.0025));
    let display = materials.add(StandardMaterial {
        base_color: Color::srgb(0.05, 0.2, 0.22),
        emissive: LinearRgba::rgb(0.0, 3.5, 4.0),
        opaque_render_method: bevy::material::OpaqueRendererMethod::Forward,
        ..default()
    });

    for (index, weapon) in game.sim.weapons.iter().enumerate() {
        let gun = spawn_weapon(
            &mut commands,
            &mut meshes,
            &mut materials,
            &surfaces,
            weapon,
            index,
        );
        commands.entity(pivot).add_child(gun);
        for digit in 0..2 {
            for bit in 0..7 {
                let local = segment_transform(digit, bit);
                // Determines which mesh to use based on the segment bit position.
                let mesh = if bit == 0 || bit == 3 || bit == 6 {
                    horiz.clone()
                } else {
                    vert.clone()
                };
                // Spawns a new entity for each ammo segment and adds it as a child of the gun.
                let seg = commands
                    .spawn((
                        AmmoSeg { digit, bit },
                        WeaponView { index },
                        Mesh3d(mesh),
                        MeshMaterial3d(display.clone()),
                        local,
                        RenderLayers::layer(VIEW_LAYER),
                        NotShadowCaster,
                        Visibility::default(),
                    ))
                    .id();
                commands.entity(gun).add_child(seg);
            }
        }
    }

    commands.insert_resource(Feel::new(cfg, stamp, game.sim.active));
}

fn arms_transform(cfg: &ViewmodelFeel) -> Transform {
    Transform {
        translation: Vec3::from_array(cfg.arms.offset),
        rotation: euler(deg3(cfg.arms.rot)),
        scale: Vec3::splat(cfg.arms.scale.max(0.01)),
    }
}

/// Spawns a new weapon entity and returns its ID.
fn spawn_weapon(
    commands: &mut Commands,
    meshes: &mut Assets<Mesh>,
    materials: &mut Assets<StandardMaterial>,
    surfaces: &Surfaces,
    weapon: &WeaponDef,
    index: usize,
) -> Entity {
    let mut body = materials
        .get(&surfaces.gunmetal)
        .expect("weapon material")
        .clone();
    body.base_color = camo(&weapon.camo);
    let body = materials.add(body);
    let root = commands
        .spawn((
            WeaponView { index },
            Transform::default(),
            Visibility::default(),
            RenderLayers::layer(VIEW_LAYER),
        ))
        .id();
    crate::weapon_model::build(commands, meshes, surfaces, body, root, weapon, index);
    root
}

/// Calculates local transform for each segment of the weapon display.
fn segment_transform(digit: u8, bit: u8) -> Transform {
    // Calculates the x-coordinate for the segment transform.
    let x = -0.09 + digit as f32 * 0.026;
    // Matches the bit value to determine y and z coordinates for the segment transform.
    let (y, z) = match bit {
        0 => (0.014, -0.02),
        1 => (0.007, -0.02),
        2 => (0.007, -0.02),
        3 => (0.0, -0.02),
        4 => (-0.007, -0.02),
        5 => (-0.007, -0.02),
        _ => (-0.014, -0.02),
    };
    // Adjusts the x-coordinate further based on the bit value.
    let x = match bit {
        1 | 4 => x - 0.006,
        2 | 5 => x + 0.006,
        _ => x,
    };
    Transform::from_xyz(x, y + 0.08, z + 0.19)
}

fn aim_rotation(yaw: f32, pitch: f32, roll: f32) -> Quat {
    let cp = pitch.cos();
    let look = Vec3::new(yaw.sin() * cp, pitch.sin(), yaw.cos() * cp);
    let look = look.normalize_or_zero();
    // Checks if the look vector is too short to avoid unstable rotations.
    if look.length_squared() < 0.5 {
        return Quat::IDENTITY;
    }
    // A shortest-arc rotation becomes unstable near +Z and can invert camera up.
    let aimed = Transform::IDENTITY.looking_to(look, Vec3::Y).rotation;
    Quat::from_axis_angle(look, roll) * aimed
}

/// Returns camo color based on name.
fn camo(name: &str) -> Color {
    match name {
        "night_ops" => Color::srgb(0.55, 0.61, 0.68),
        "sand" => Color::srgb(0.98, 0.82, 0.57),
        "amber_hex" => Color::srgb(0.98, 0.64, 0.23),
        _ => Color::srgb(0.78, 0.81, 0.84),
    }
}

/// Converts PoseDef to Pose.
fn pose_of(def: &PoseDef) -> Pose {
    Pose {
        pos: Vec3::from_array(def.offset),
        rot: deg3(def.rot),
    }
}

/// Smooth bump that is 1 at `center` and 0 beyond `width` either side.
fn bump(t: f32, center: f32, width: f32) -> f32 {
    smoothstep(1.0 - ((t - center) / width.max(1e-4)).abs())
}

#[allow(clippy::too_many_arguments, clippy::type_complexity)]
pub(crate) fn animate(
    game: Res<Game>,
    mut feel: ResMut<Feel>,
    mut latch: ResMut<Latch>,
    time: Res<Time>,
    mut rig: Query<&mut Transform, With<PlayerRig>>,
    mut world_cam: Query<&mut Projection, With<WorldCamera>>,
    mut view_root: Query<
        &mut Transform,
        (
            With<ViewmodelRoot>,
            Without<PlayerRig>,
            Without<WeaponPivot>,
        ),
    >,
    mut pivot: Query<
        &mut Transform,
        (
            With<WeaponPivot>,
            Without<PlayerRig>,
            Without<ViewmodelRoot>,
        ),
    >,
    mut mags: Query<
        (&MagMount, &mut Transform),
        (
            Without<PlayerRig>,
            Without<ViewmodelRoot>,
            Without<WeaponPivot>,
        ),
    >,
    mut weapons: Query<(&WeaponView, &mut Visibility), Without<AmmoSeg>>,
    mut segments: Query<(&AmmoSeg, &WeaponView, &mut Visibility), Without<ViewmodelRoot>>,
) {
    // Limits the delta time to prevent excessive updates.
    let dt = time.delta_secs().min(0.05);
    let f = feel.as_mut();
    let cfg = &f.cfg;
    let sim = &game.sim;
    // Retrieves the active weapon from the simulation.
    let weapon = sim.weapons.get(sim.active);
    f.since_shot += dt;
    f.time += dt;

    let speed = sim.horizontal_speed();
    let grounded = sim.player.grounded;
    let sliding = sim.is_sliding();
    let wallrun = sim.is_wall_running();
    let mantling = sim.is_mantling();
    let grappling = matches!(
        sim.player.locomotion,
        Locomotion::GrappleZip { .. } | Locomotion::GrapplePendulum { .. }
    );
    let forward = Vec3::new(latch.yaw.sin(), 0.0, latch.yaw.cos());
    let right = forward.cross(Vec3::Y).normalize_or_zero();
    let lateral = sim.player.vel.dot(right);
    let ads = ease_in_out_sine(sim.ads);
    let hip = 1.0 - ads;

    // Recoil: one non-looping kick per shot into springs that settle by themselves.
    let shots = game.fx.shots.len();
    if shots > 0 {
        let scale = weapon
            .map(|w| (w.recoil_pitch / 0.016).clamp(0.3, 3.0) * w.hands.kick)
            .unwrap_or(1.0)
            * (1.0 + (cfg.recoil.ads_scale - 1.0) * ads);
        let r = &cfg.recoil;
        for _ in 0..shots.min(3) {
            let ry = hash01(&mut f.seed);
            let rr = hash01(&mut f.seed);
            f.recoil_pos.kick(
                Vec3::new(ry * 0.15 * r.kick_back, r.kick_up, r.kick_back) * scale,
                r.pos_spring,
            );
            f.recoil_rot.kick(
                Vec3::new(
                    r.kick_pitch.to_radians(),
                    r.kick_yaw.to_radians() * ry,
                    r.kick_roll.to_radians() * rr,
                ) * scale,
                r.rot_spring,
            );
            f.camera_kick.kick(
                Vec3::new(
                    r.camera_pitch.to_radians(),
                    r.camera_yaw.to_radians() * ry,
                    0.0,
                ) * scale,
                r.camera_spring,
            );
        }
        f.since_shot = 0.0;
    }

    // Weapon switch: lower the old weapon, then snap the new one up.
    if sim.active != f.last_active {
        f.swap_from = f.last_active;
        f.last_active = sim.active;
        f.swap_total = sim.swap;
        f.inspect = None;
    }
    f.shown = sim.active;
    let mut switch_pose = Pose::default();
    if sim.swap > 0.0 && f.swap_total > 0.0 {
        let u = 1.0 - sim.swap / f.swap_total;
        let split = cfg.switch.drop_fraction.clamp(0.05, 0.95);
        let drop = Pose {
            pos: Vec3::from_array(cfg.switch.drop),
            rot: deg3(cfg.switch.drop_rot),
        };
        if u < split {
            f.shown = f.swap_from;
            switch_pose = drop.scaled(ease_in_cubic(u / split));
        } else {
            let raise = ease_out_back((u - split) / (1.0 - split), cfg.switch.raise_overshoot);
            switch_pose = drop.scaled(1.0 - raise);
        }
    }

    // Reload: procedural keyframes for mag out, mag in and the rack.
    let mut reload_u = None;
    let mut reload_pose = Pose::default();
    let mut mag_pose = Pose::default();
    if let (true, Some(w)) = (sim.reload > 0.0, weapon) {
        let u = (1.0 - sim.reload / w.reload_seconds.max(1e-3)).clamp(0.0, 1.0);
        reload_u = Some(u);
        reload_pose = sample(&cfg.reload.gun, u);
        mag_pose = sample(&cfg.reload.mag, u);
        if !f.rack_done && u >= cfg.reload.rack_at {
            f.rack_done = true;
            f.recoil_pos.kick(
                Vec3::new(0.0, 0.0, cfg.reload.rack_kick),
                cfg.recoil.pos_spring,
            );
            f.recoil_rot.kick(
                Vec3::new(-3.0_f32.to_radians(), 0.0, 5.0_f32.to_radians()),
                cfg.recoil.rot_spring,
            );
        }
    } else {
        f.rack_done = false;
    }

    // Inspect flourish: flair only, cancelled by firing, aiming or moving.
    if latch.inspect_pressed {
        latch.inspect_pressed = false;
        if sim.reload <= 0.0 && sim.swap <= 0.0 && sim.ads < 0.1 {
            f.inspect = Some(0.0);
        }
    }
    let moving = speed > cfg.inspect.cancel_speed || !grounded || sliding;
    if f.inspect.is_some()
        && (shots > 0 || sim.ads > 0.05 || sim.reload > 0.0 || sim.swap > 0.0 || moving)
    {
        f.inspect = None;
    }
    if let Some(u) = f.review_inspect {
        f.inspect = Some(u * cfg.inspect.duration);
    } else if let Some(t) = f.inspect.as_mut() {
        *t += dt;
    }
    match f.inspect {
        Some(t) if t < cfg.inspect.duration => {
            f.inspect_pose = sample(&cfg.inspect.keys, t / cfg.inspect.duration.max(0.1));
            f.inspect_weight = 1.0;
        }
        _ => {
            f.inspect = None;
            f.inspect_weight = damp(f.inspect_weight, 0.0, cfg.inspect.cancel_rate, dt);
        }
    }

    // Locomotion pose blends.
    let sprint_target = grounded
        && !sliding
        && speed > cfg.sprint.speed
        && sim.ads < 0.1
        && f.since_shot > cfg.sprint.fire_block
        && sim.reload <= 0.0
        && f.inspect.is_none();
    f.sprint = damp(
        f.sprint,
        sprint_target as u8 as f32,
        cfg.sprint.pose.rate,
        dt,
    );
    f.slide = damp(f.slide, sliding as u8 as f32, cfg.slide.pose.rate, dt);
    // Sets the wall side based on player's wall normal.
    if wallrun {
        f.wall_side = sim.player.wall_normal.dot(right).signum();
    }
    f.wall = damp(f.wall, wallrun as u8 as f32, cfg.wallrun.rate, dt);
    f.grapple = damp(f.grapple, grappling as u8 as f32, cfg.grapple.rate, dt);
    let mantle_target = if mantling {
        1.0
    } else {
        (sim.player.mantle_dip * 4.0).min(1.0)
    };
    f.mantle = damp(f.mantle, mantle_target, cfg.mantle.rate, dt);
    let cant_target = if sliding && f.since_shot < cfg.slide.fire_hold {
        -cfg.slide.fire_cant.to_radians()
    } else {
        0.0
    };
    f.cant = damp(f.cant, cant_target, 16.0, dt);

    // Figure-eight bob, phase driven by distance so it locks to real footsteps.
    let bob_target = if wallrun {
        cfg.bob.wallrun_scale
    } else if grounded && !sliding {
        (speed / 1.5).min(1.0)
    } else {
        0.0
    };
    f.bob_weight = damp(f.bob_weight, bob_target, cfg.bob.blend_rate, dt);
    f.bob_phase =
        (f.bob_phase + speed * dt / cfg.bob.stride.max(0.1) * std::f32::consts::PI).rem_euclid(TAU);
    let pace = (speed / cfg.bob.sprint_speed.max(0.1)).clamp(0.0, 1.0);
    let walk = Vec2::from_array(cfg.bob.walk_amp);
    let run = Vec2::from_array(cfg.bob.sprint_amp);
    let amp = walk.lerp(run, pace) * f.bob_weight * (1.0 + (cfg.bob.ads_scale - 1.0) * ads);
    let eight = figure_eight(f.bob_phase);
    let bob_pos = Vec3::new(eight.x * amp.x, eight.y * amp.y, 0.0);
    let bob_w = f.bob_weight * pace * (1.0 + (cfg.bob.ads_scale - 1.0) * ads);
    let bob_rot = Vec3::new(
        eight.y * cfg.bob.roll_deg.to_radians() * 0.35,
        0.0,
        eight.x * cfg.bob.roll_deg.to_radians(),
    ) * bob_w;

    // Sway from look velocity (pixels per second, so it ignores frame rate)
    // and from sideways movement.
    let look = f.mouse / dt.max(1e-4);
    f.mouse = Vec2::ZERO;
    let sway_scale = 1.0 + (cfg.ads.sway_scale - 1.0) * ads;
    let max = cfg.sway.max_deg.to_radians();
    let yaw_lag = (look.x * cfg.sway.look_rot[0].to_radians()).clamp(-max, max);
    let pitch_lag = (look.y * cfg.sway.look_rot[1].to_radians()).clamp(-max, max);
    let sway_rot_target = Vec3::new(
        pitch_lag,
        yaw_lag,
        -yaw_lag * 0.6 - lateral * cfg.sway.move_roll.to_radians(),
    );
    let sway_pos_target = Vec3::new(
        (-look.x * cfg.sway.look_pos[0]).clamp(-0.03, 0.03) - lateral * cfg.sway.move_lag,
        (look.y * cfg.sway.look_pos[1]).clamp(-0.03, 0.03),
        0.0,
    );
    f.sway_pos
        .tick(sway_pos_target * sway_scale, cfg.sway.spring, dt);
    f.sway_rot
        .tick(sway_rot_target * sway_scale, cfg.sway.spring, dt);
    f.recoil_pos.tick(Vec3::ZERO, cfg.recoil.pos_spring, dt);
    f.recoil_rot.tick(Vec3::ZERO, cfg.recoil.rot_spring, dt);

    // Jump lift and landing dip scaled by how fast you came down.
    let im = &cfg.impact;
    if !grounded {
        f.max_fall = f.max_fall.max(-sim.player.vel.y);
    }
    if grounded && !f.was_grounded {
        let s = landing_strength(f.max_fall, im.min_fall, im.max_fall);
        // Calculates landing strength based on fall distance.
        if s > 0.0 {
            // Generates a random factor for impact effects.
            let rr = hash01(&mut f.seed);
            f.impact_pos
                .kick(Vec3::new(0.0, -im.land_dip, 0.012) * s, im.pos_spring);
            f.impact_rot.kick(
                Vec3::new(-im.land_pitch.to_radians(), 0.0, 2.5_f32.to_radians() * rr) * s,
                im.rot_spring,
            );
            let c = &cfg.camera;
            f.camera_shake.kick(
                Vec3::new(
                    -c.land_pitch.to_radians(),
                    -c.land_dip,
                    c.land_roll.to_radians() * rr,
                ) * s,
                c.shake_spring,
            );
        }
        f.max_fall = 0.0;
    }
    if !grounded && f.was_grounded && sim.player.vel.y > 1.0 {
        f.impact_pos
            .kick(Vec3::new(0.0, im.jump_lift, 0.0), im.pos_spring);
        f.impact_rot.kick(
            Vec3::new(im.jump_pitch.to_radians(), 0.0, 0.0),
            im.rot_spring,
        );
    }
    f.was_grounded = grounded;
    // Calculates inertia target based on vertical velocity.
    let inertia_target = if !grounded && !wallrun && !grappling {
        (-sim.player.vel.y * im.air_inertia).clamp(-im.air_inertia_max, im.air_inertia_max)
    } else {
        0.0
    };
    f.inertia = damp(f.inertia, inertia_target, 10.0, dt);
    f.impact_pos.tick(Vec3::ZERO, im.pos_spring, dt);
    f.impact_rot.tick(Vec3::ZERO, im.rot_spring, dt);
    f.camera_kick.tick(Vec3::ZERO, cfg.recoil.camera_spring, dt);
    f.camera_shake.tick(Vec3::ZERO, cfg.camera.shake_spring, dt);

    // Compose the body layer.
    let ads_pos = weapon
        .map(|w| {
            Vec3::new(
                -w.optic_offset[0],
                -(w.optic_offset[1] + cfg.ads.sight_height),
                cfg.ads.depth,
            )
        })
        .unwrap_or(Vec3::from_array(cfg.base));
    // Interpolates between base and ADS positions.
    let mut pos = Vec3::from_array(cfg.base).lerp(ads_pos, ads);
    let mut rot = Vec3::ZERO;
    let side = f.wall_side;
    let wall = Pose {
        pos: Vec3::new(
            cfg.wallrun.offset[0] * side,
            cfg.wallrun.offset[1],
            cfg.wallrun.offset[2],
        ),
        rot: Vec3::new(
            cfg.wallrun.rot[0].to_radians(),
            -cfg.wallrun.rot[1].to_radians() * side,
            -cfg.wallrun.rot[2].to_radians() * side,
        ),
    };
    // Iterates through different pose layers with their respective weights.
    for (layer, weight) in [
        (pose_of(&cfg.sprint.pose), f.sprint),
        (pose_of(&cfg.slide.pose), f.slide * hip),
        (wall, f.wall * hip),
        (pose_of(&cfg.grapple), f.grapple),
        (pose_of(&cfg.mantle), f.mantle),
    ] {
        pos += layer.pos * weight;
        rot += layer.rot * weight;
    }
    // Calculates breath animation phase and amount.
    let breath_phase = TAU * cfg.ads.breath_rate * f.time;
    let breath_amount = cfg.ads.breath_deg.to_radians() * (ads + cfg.ads.idle_breath * hip);
    let breath = Vec3::new(
        breath_phase.sin() * breath_amount,
        (breath_phase * 0.5 + 1.3).sin() * breath_amount * 0.7,
        0.0,
    );
    // Scales impact effects based on ADS state.
    let impact_scale = 1.0 - 0.6 * ads;
    pos += bob_pos
        + f.sway_pos.value
        + f.recoil_pos.value
        + f.impact_pos.value * impact_scale
        + Vec3::Y * f.inertia * hip
        + switch_pose.pos;
    rot += bob_rot
        + f.sway_rot.value
        + f.recoil_rot.value
        + f.impact_rot.value * impact_scale
        + breath
        + switch_pose.rot
        + Vec3::Z * f.cant;
    f.root_tf = Transform::from_translation(pos).with_rotation(euler(rot));
    if let Ok(mut root) = view_root.single_mut() {
        *root = f.root_tf;
    }

    // Weapon layer: reload and inspect turn the gun inside the hands.
    let inspect_rot = Quat::IDENTITY.slerp(f.inspect_pose.quat(), f.inspect_weight);
    let pivot_tf = Transform {
        translation: reload_pose.pos + f.inspect_pose.pos * f.inspect_weight,
        rotation: reload_pose.quat() * inspect_rot,
        scale: Vec3::ONE,
    };
    if let Ok(mut p) = pivot.single_mut() {
        *p = pivot_tf;
    }
    f.pivot_rot = pivot_tf.rotation;
    let mut mag_local = None;
    for (mag, mut tf) in &mut mags {
        if mag.index == f.shown {
            tf.translation = mag.base + mag_pose.pos;
            tf.rotation = mag_pose.quat();
            mag_local = Some(tf.translation);
        } else {
            tf.translation = mag.base;
            tf.rotation = Quat::IDENTITY;
        }
    }

    // Wrist targets for the arms.
    let shown_weapon = sim.weapons.get(f.shown);
    let hands = shown_weapon.map(|w| w.hands.clone()).unwrap_or_default();
    f.hand_right = pivot_tf.transform_point(Vec3::from_array(hands.grip));
    let mut left = pivot_tf.transform_point(Vec3::from_array(hands.support));
    let mut on_gun = 1.0;
    if let (Some(u), Some(mag)) = (reload_u, mag_local) {
        // Left hand strips the old mag, brings the new one, then racks.
        let grab = (mag_pose.pos.length() / 0.03).clamp(0.0, 1.0);
        let under_mag = pivot_tf.transform_point(mag + Vec3::new(-0.02, -0.07, 0.02));
        left = left.lerp(under_mag, grab);
        let rack = bump(u, cfg.reload.rack_at, 0.08);
        let handle = pivot_tf.transform_point(Vec3::new(-0.07, 0.02, -0.02));
        left = left.lerp(handle, rack);
    }
    let launcher = Vec3::new(-0.16, 0.04, -0.34);
    left = left.lerp(launcher, f.grapple);
    on_gun *= 1.0 - f.grapple;
    f.hand_left = left;
    f.left_on_gun = on_gun;

    // Camera: tiny head bob, strafe roll, wall run roll, landing shake and recoil punch.
    let c = &cfg.camera;
    let wall_roll = f.wall * side * c.wallrun_roll.to_radians();
    let strafe = (lateral / kinetic_sim::SPRINT_SPEED).clamp(-1.0, 1.0)
        * c.strafe_roll.to_radians()
        * (grounded as u8 as f32);
    let slide_roll = f.slide * latch.strafe * c.slide_roll.to_radians();
    f.roll = damp(f.roll, wall_roll + strafe + slide_roll, c.roll_rate, dt);
    let head_bob = f.bob_weight * pace * hip;
    let cam_bob_y = eight.y * c.bob_height * head_bob;
    let cam_bob_roll = eight.x * c.bob_roll.to_radians() * head_bob;
    f.eye = damp(f.eye, sim.eye_height(), 16.0, dt);
    let dip = sim.player.mantle_dip;
    let shake = f.camera_shake.value;
    let kick = f.camera_kick.value;
    if let Ok(mut rig) = rig.single_mut() {
        rig.translation = sim.player.pos + Vec3::Y * (f.eye - dip * 0.16 + shake.y + cam_bob_y);
        // Bevy cameras look down local -Z. Aim that axis along the sim look
        // vector so yaw 0 faces the gauntlet (+Z), matching shots and movement.
        rig.rotation = aim_rotation(
            latch.yaw + kick.y,
            latch.pitch - dip * 0.2 + kick.x + shake.x,
            f.roll + cam_bob_roll + shake.z,
        );
    }
    let fov_target =
        ((speed - kinetic_sim::SPRINT_SPEED).max(0.0) * c.fov_per_speed).min(c.fov_max_kick);
    f.fov_kick += (fov_target - f.fov_kick) * blend(c.fov_rate, dt);
    if let Ok(mut projection) = world_cam.single_mut() {
        if let Projection::Perspective(perspective) = projection.as_mut() {
            let base_fov = game.settings.fov_degrees + f.fov_kick;
            let zoomed = base_fov * (1.0 + (cfg.ads.fov_scale - 1.0) * ads);
            perspective.fov = zoomed.to_radians();
        }
    }

    let shown = f.shown;
    for (weapon, mut visibility) in &mut weapons {
        *visibility = if weapon.index == shown {
            Visibility::Inherited
        } else {
            Visibility::Hidden
        };
    }
    let mag = sim.guns.get(shown).map(|gun| gun.mag).unwrap_or(0);
    for (seg, weapon, mut visibility) in &mut segments {
        if weapon.index != shown {
            *visibility = Visibility::Hidden;
            continue;
        }
        // Calculates the digit value to display based on segment and magnitude.
        let value = if seg.digit == 0 { mag / 10 } else { mag % 10 };
        // Determines if the segment should be lit based on magnitude.
        let on = mag >= 10 || seg.digit == 1;
        // Checks if the segment should be visible by comparing with DIGITS array.
        let lit = on && DIGITS[(value as usize).min(9)][seg.bit as usize];
        *visibility = if lit {
            Visibility::Inherited
        } else {
            Visibility::Hidden
        };
    }
}

/// Captures mouse movement for input handling.
pub fn capture_mouse(
    mut feel: Option<ResMut<Feel>>,
    mouse: Res<bevy::input::mouse::AccumulatedMouseMotion>,
) {
    if let Some(feel) = feel.as_mut() {
        feel.mouse += mouse.delta;
    }
}

/// Hot reloads viewmodel_feel.ron twice a second while the game runs.
pub fn reload_feel(time: Res<Time>, game: Res<Game>, mut feel: ResMut<Feel>, mut wait: Local<f32>) {
    *wait += time.delta_secs();
    if *wait < 0.5 {
        // Skips reloading if less than half a second has passed.
        return;
    }
    *wait = 0.0;
    // Gets the timestamp of the current feel configuration file.
    let stamp = crate::persist::feel_stamp(&game.asset_root);
    if stamp.is_none() || stamp == feel.stamp {
        // Skips reloading if no new stamp or same as existing stamp.
        return;
    }
    feel.stamp = stamp;
    if let Some(cfg) = crate::persist::try_load_feel(&game.asset_root) {
        feel.cfg = cfg;
    }
}

/// One arm: shoulder, elbow and wrist bones with their rest transforms.
struct ArmChain {
    bones: [Entity; 3],
    rest: [Transform; 3],
}

#[derive(Resource)]
pub struct ArmsRig {
    right: ArmChain,
    left: ArmChain,
    fingers: Vec<(Entity, Transform, bool)>,
}

/// Checks if an entity is under another in the hierarchy.
fn under(entity: Entity, ancestor: Entity, parents: &Query<&ChildOf>) -> bool {
    // Starts from the given entity and traverses up the hierarchy.
    let mut current = entity;
    for _ in 0..64 {
        let Ok(parent) = parents.get(current) else {
            return false;
        };
        if parent.parent() == ancestor {
            return true;
        }
        current = parent.parent();
    }
    false
}

/// Puts the arms GLB on the viewmodel layer and finds its bones once the
/// scene has spawned.
#[allow(clippy::type_complexity)]
pub fn arms_setup(
    mut commands: Commands,
    rig: Option<Res<ArmsRig>>,
    anchor: Query<Entity, With<ArmsAnchor>>,
    parents: Query<&ChildOf>,
    meshes: Query<Entity, (With<Mesh3d>, Without<RenderLayers>)>,
    names: Query<(Entity, &Name, &Transform)>,
) {
    let Ok(anchor) = anchor.single() else {
        return;
    };
    for entity in &meshes {
        // Checks if mesh is under the arms anchor in the scene hierarchy.
        if under(entity, anchor, &parents) {
            debug!("KINETIC arms: tagging mesh {entity:?} for the viewmodel layer");
            commands.entity(entity).insert((
                RenderLayers::layer(VIEW_LAYER),
                NotShadowCaster,
                NoFrustumCulling,
            ));
        }
    }
    if rig.is_some() {
        return;
    }
    let mut found: Vec<(Entity, String, Transform)> = Vec::new();
    for (entity, name, tf) in &names {
        let name = name.as_str();
        if (name.starts_with("Arm_") || name.starts_with("Hand_") || name.starts_with("Finger_"))
            && under(entity, anchor, &parents)
        {
            found.push((entity, name.to_string(), *tf));
        }
    }
    let pick = |prefix: &str| {
        found
            .iter()
            .find(|(_, n, _)| n.starts_with(prefix))
            .map(|(e, _, t)| (*e, *t))
    };
    let chain = |side: &str| -> Option<ArmChain> {
        let a = pick(&format!("Arm_1.{side}"))?;
        let b = pick(&format!("Arm_2.{side}"))?;
        let c = pick(&format!("Hand_1.{side}"))?;
        Some(ArmChain {
            bones: [a.0, b.0, c.0],
            rest: [a.1, b.1, c.1],
        })
    };
    let (Some(right), Some(left)) = (chain("R"), chain("L")) else {
        return;
    };
    let fingers = found
        .iter()
        .filter(|(_, n, _)| n.starts_with("Finger_") && !n.contains("_end"))
        .map(|(e, n, t)| (*e, *t, n.starts_with("Finger_1_")))
        .collect();
    let all_named = names
        .iter()
        .filter(|(_, n, _)| n.as_str().starts_with("Arm_1.R"))
        .count();
    info!(
        "KINETIC arms: rig found, {} named bones under the anchor, {all_named} named Arm_1.R overall",
        found.len()
    );
    commands.insert_resource(ArmsRig {
        right,
        left,
        fingers,
    });
}

/// Marks an arms mesh whose material was switched to forward rendering.
#[derive(Component)]
pub struct ArmsForward;

/// The viewmodel camera draws forward only (see Surfaces::forward_copy), so the
/// arms GLB materials get forward copies once they finish loading.
#[allow(clippy::type_complexity)]
pub fn arms_materials(
    mut commands: Commands,
    anchor: Query<Entity, With<ArmsAnchor>>,
    parents: Query<&ChildOf>,
    mut meshes: Query<
        (Entity, &mut MeshMaterial3d<StandardMaterial>),
        (With<RenderLayers>, Without<ArmsForward>),
    >,
    mut materials: ResMut<Assets<StandardMaterial>>,
) {
    let Ok(anchor) = anchor.single() else {
        return;
    };
    for (entity, mut material) in &mut meshes {
        if !under(entity, anchor, &parents) {
            continue;
        }
        let Some(source) = materials.get(&material.0) else {
            continue;
        };
        let mut forward = source.clone();
        forward.opaque_render_method = bevy::material::OpaqueRendererMethod::Forward;
        material.0 = materials.add(forward);
        commands.entity(entity).insert(ArmsForward);
    }
}

/// Product of local transforms from just under `anchor` down to `entity`.
fn to_anchor(
    entity: Entity,
    anchor: Entity,
    transforms: &Query<&mut Transform, Without<ArmsAnchor>>,
    parents: &Query<&ChildOf>,
) -> Affine3A {
    let mut chain = Affine3A::IDENTITY;
    let mut current = entity;
    for _ in 0..64 {
        if current == anchor {
            break;
        }
        if let Ok(tf) = transforms.get(current) {
            chain = tf.compute_affine() * chain;
        }
        let Ok(parent) = parents.get(current) else {
            break;
        };
        current = parent.parent();
    }
    chain
}

/// Extracts rotation from an affine transformation matrix.
fn rotation_of(affine: Affine3A) -> Quat {
    affine.to_scale_rotation_translation().1
}

#[allow(clippy::too_many_arguments)]
fn solve_arm(
    chain: &ArmChain,
    anchor: Entity,
    target: Vec3,
    pole: Vec3,
    hand_rot: Quat,
    transforms: &mut Query<&mut Transform, Without<ArmsAnchor>>,
    parents: &Query<&ChildOf>,
) {
    let [upper, lower, hand] = chain.bones;
    for (bone, rest) in chain.bones.iter().zip(chain.rest.iter()) {
        if let Ok(mut tf) = transforms.get_mut(*bone) {
            *tf = *rest;
        }
    }
    let Ok(parent) = parents.get(upper).map(|p| p.parent()) else {
        return;
    };
    let g_parent = to_anchor(parent, anchor, transforms, parents);
    let l_upper = chain.rest[0].compute_affine();
    let l_lower = chain.rest[1].compute_affine();
    let l_hand = chain.rest[2].compute_affine();
    let g_upper = g_parent * l_upper;
    let g_lower = g_upper * l_lower;
    let g_hand = g_lower * l_hand;
    let shoulder = Vec3::from(g_upper.translation);
    let elbow = Vec3::from(g_lower.translation);
    let wrist = Vec3::from(g_hand.translation);
    let upper_len = (elbow - shoulder).length();
    let lower_len = (wrist - elbow).length();
    if upper_len < 1e-4 || lower_len < 1e-4 {
        return;
    }
    let new_elbow = two_bone_elbow(shoulder, target, upper_len, lower_len, pole);
    if std::env::var("KINETIC_DEBUG_ARMS").is_ok() {
        info!("KINETIC arms ik: shoulder {shoulder} elbow {elbow} wrist {wrist} target {target} new elbow {new_elbow}");
    }
    let q1 = Quat::from_rotation_arc(
        (elbow - shoulder).normalize(),
        (new_elbow - shoulder).normalize(),
    );
    let upper_rot = q1 * rotation_of(g_upper);
    let upper_local = rotation_of(g_parent).inverse() * upper_rot;
    if let Ok(mut tf) = transforms.get_mut(upper) {
        tf.rotation = upper_local;
    }
    let mut l_upper_new = chain.rest[0];
    l_upper_new.rotation = upper_local;
    let g_upper = g_parent * l_upper_new.compute_affine();
    let g_lower = g_upper * l_lower;
    let elbow_now = Vec3::from(g_lower.translation);
    let wrist_now = Vec3::from((g_lower * l_hand).translation);
    let q2 = Quat::from_rotation_arc(
        (wrist_now - elbow_now).normalize_or(Vec3::NEG_Z),
        (target - elbow_now).normalize_or(Vec3::NEG_Z),
    );
    let lower_rot = q2 * rotation_of(g_lower);
    let lower_local = rotation_of(g_upper).inverse() * lower_rot;
    if let Ok(mut tf) = transforms.get_mut(lower) {
        tf.rotation = lower_local;
    }
    // Wrist keeps its rest orientation relative to the weapon.
    let wrist_rot = hand_rot * rotation_of(g_hand);
    if let Ok(mut tf) = transforms.get_mut(hand) {
        tf.rotation = lower_rot.inverse() * wrist_rot;
    }
}

/// Two bone IK: right wrist to the grip, left wrist to the support point,
/// magazine, charging handle or grapple pose.
pub fn arms_ik(
    feel: Res<Feel>,
    rig: Option<Res<ArmsRig>>,
    mut anchor: Query<(Entity, &mut Transform), With<ArmsAnchor>>,
    mut transforms: Query<&mut Transform, Without<ArmsAnchor>>,
    parents: Query<&ChildOf>,
) {
    let (Some(rig), Ok((anchor, mut anchor_tf))) = (rig, anchor.single_mut()) else {
        return;
    };
    // The arms ride the body motion but only part of its rotation, so a 45
    // degree slide cant or a sprint tilt never swings the shoulders into view.
    let root = feel.root_tf;
    let follow = Quat::IDENTITY.slerp(root.rotation, feel.cfg.arms.follow_rotation);
    let base = arms_transform(&feel.cfg);
    *anchor_tf = Transform {
        translation: root.translation + follow * base.translation,
        rotation: follow * base.rotation,
        scale: base.scale,
    };
    let anchor_tf = *anchor_tf;
    // Checks if the environment variable is set to skip arm calculations.
    if std::env::var("KINETIC_ARMS_REST").is_ok() {
        return;
    }
    let arms = &feel.cfg.arms;
    // Calculates the inverse affine transformation for converting coordinates.
    let to_local = anchor_tf.compute_affine().inverse();
    let anchor_rot = anchor_tf.rotation;
    // Defines a closure to transform quaternions relative to the anchor's rotation.
    let in_anchor = |q: Quat| anchor_rot.inverse() * q * anchor_rot;
    // Hand targets come in ViewmodelRoot space; move them to camera space.
    let gun_rot = in_anchor(root.rotation * feel.pivot_rot);
    // Transforms the right hand target position from root to local space.
    let right_target = to_local.transform_point3(root.transform_point(feel.hand_right));
    // Transforms the left hand target position from root to local space.
    let left_target = to_local.transform_point3(root.transform_point(feel.hand_left));
    // Transforms the right pole vector from base to local space.
    let pole_r = to_local.transform_vector3(Vec3::from_array(arms.pole_right));
    // Transforms the left pole vector from base to local space.
    let pole_l = to_local.transform_vector3(Vec3::from_array(arms.pole_left));
    let right_rot = gun_rot * in_anchor(euler(deg3(arms.hand_rot_right)));
    let left_rot = Quat::IDENTITY.slerp(gun_rot, feel.left_on_gun)
        * in_anchor(euler(deg3(arms.hand_rot_left)));
    solve_arm(
        &rig.right,
        anchor,
        right_target,
        pole_r,
        right_rot,
        &mut transforms,
        &parents,
    );
    solve_arm(
        &rig.left,
        anchor,
        left_target,
        pole_l,
        left_rot,
        &mut transforms,
        &parents,
    );
    for (bone, rest, thumb) in &rig.fingers {
        let curl = if *thumb {
            arms.thumb_curl
        } else {
            arms.finger_curl
        };
        if let Ok(mut tf) = transforms.get_mut(*bone) {
            tf.rotation = rest.rotation * Quat::from_rotation_x(curl.to_radians());
        }
    }
}

/// Debug only (KINETIC_DEBUG_ARMS): where the right wrist really ended up.
pub fn arms_debug(
    rig: Option<Res<ArmsRig>>,
    feel: Res<Feel>,
    anchor: Query<&GlobalTransform, With<ArmsAnchor>>,
    globals: Query<(&GlobalTransform, &Transform)>,
    mut frames: Local<u32>,
) {
    if std::env::var("KINETIC_DEBUG_ARMS").is_err() {
        return;
    }
    let (Some(rig), Ok(anchor)) = (rig, anchor.single()) else {
        return;
    };
    *frames += 1;
    if *frames % 60 != 0 {
        return;
    }
    if let Ok((g, t)) = globals.get(rig.right.bones[2]) {
        let local = anchor.affine().inverse().transform_point3(g.translation());
        info!(
            "KINETIC arms debug: wrist anchor-space {local} local rot {:?} rest rot {:?} target root {}",
            t.rotation, rig.right.rest[2].rotation, feel.hand_right
        );
    }
    if let Ok((_, t)) = globals.get(rig.right.bones[0]) {
        info!(
            "KINETIC arms debug: upper rot now {:?} rest {:?}",
            t.rotation, rig.right.rest[0].rotation
        );
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn camera_keeps_world_up_when_looking_along_course() {
        for yaw in [0.0, 0.001, 1.0, std::f32::consts::PI, 5.9] {
            for pitch in [-1.4_f32, -0.1, 0.0, 0.1, 1.4] {
                let rotation = aim_rotation(yaw, pitch, 0.0);
                let look = Vec3::new(
                    yaw.sin() * pitch.cos(),
                    pitch.sin(),
                    yaw.cos() * pitch.cos(),
                );
                assert!((rotation * Vec3::NEG_Z - look).length() < 0.0001);
                assert!((rotation * Vec3::Y).dot(Vec3::Y) > 0.0);
            }
        }
    }

    #[test]
    fn bump_peaks_at_center_and_fades() {
        assert!((bump(0.5, 0.5, 0.1) - 1.0).abs() < 1e-6);
        assert_eq!(bump(0.7, 0.5, 0.1), 0.0);
        assert!(bump(0.55, 0.5, 0.1) > 0.0 && bump(0.55, 0.5, 0.1) < 1.0);
    }

    #[test]
    fn shipped_inspect_ends_where_it_started() {
        let feel = kinetic_protocol::builtin_feel();
        let end = sample(&feel.inspect.keys, 1.0).quat();
        assert!(end.angle_between(Quat::IDENTITY) < 1e-3);
        let start = sample(&feel.inspect.keys, 0.0).quat();
        assert!(start.angle_between(Quat::IDENTITY) < 1e-3);
        for track in [&feel.reload.gun, &feel.reload.mag] {
            let p = sample(track, 1.0);
            assert!(p.pos.length() < 1e-5 && p.rot.length() < 1e-5);
        }
    }
}
