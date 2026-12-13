//! Procedural viewmodel: sway, figure-eight bob, recoil, ADS, slide cant.
//!
//! Guns are built from primitives with optic, muzzle, underbarrel, and magazine
//! sockets so the v0.2.0 gunsmith has somewhere to hang parts.

use crate::surface::Surfaces;
use bevy::camera::visibility::RenderLayers;
use bevy::light::NotShadowCaster;
use bevy::prelude::*;
use kinetic_protocol::WeaponDef;

use crate::input::Latch;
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

#[derive(Component)]
pub struct WorldCamera;

#[derive(Component)]
pub struct ViewmodelRoot;

#[derive(Component)]
pub(crate) struct WeaponView {
    index: usize,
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
    pub sway: Spring,
    pub recoil_pos: Spring,
    pub recoil_rot: Spring,
    pub bob: f32,
    pub roll: f32,
    pub eye: f32,
    pub cant: f32,
    pub since_shot: f32,
    pub mouse: Vec2,
}

pub struct Spring {
    pub value: Vec3,
    pub vel: Vec3,
}

impl Spring {
    fn new() -> Self {
        Self {
            value: Vec3::ZERO,
            vel: Vec3::ZERO,
        }
    }

    fn tick(&mut self, target: Vec3, stiffness: f32, damping: f32, dt: f32) {
        let acc = (target - self.value) * stiffness - self.vel * damping;
        self.vel += acc * dt;
        self.value += self.vel * dt;
    }
}

impl Default for Feel {
    fn default() -> Self {
        Self {
            sway: Spring::new(),
            recoil_pos: Spring::new(),
            recoil_rot: Spring::new(),
            bob: 0.0,
            roll: 0.0,
            eye: 1.55,
            cant: 0.0,
            since_shot: 10.0,
            mouse: Vec2::ZERO,
        }
    }
}

pub fn spawn(
    mut commands: Commands,
    game: Res<Game>,
    mut meshes: ResMut<Assets<Mesh>>,
    mut materials: ResMut<Assets<StandardMaterial>>,
    mut images: ResMut<Assets<Image>>,
    surfaces: Res<Surfaces>,
) {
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
    let view_root = commands
        .spawn((
            ViewmodelRoot,
            Transform::from_xyz(0.18, -0.18, -0.42),
            Visibility::default(),
            RenderLayers::layer(VIEW_LAYER),
        ))
        .id();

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

    let horiz = meshes.add(Cuboid::new(0.014, 0.0025, 0.0025));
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
        commands.entity(view_root).add_child(gun);
        for digit in 0..2 {
            for bit in 0..7 {
                let local = segment_transform(digit, bit);
                let mesh = if bit == 0 || bit == 3 || bit == 6 {
                    horiz.clone()
                } else {
                    vert.clone()
                };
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

    commands.insert_resource(Feel::default());
}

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
    crate::weapon_model::build(commands, meshes, surfaces, body, root, weapon);
    root
}

fn segment_transform(digit: u8, bit: u8) -> Transform {
    let x = -0.09 + digit as f32 * 0.026;
    let (y, z) = match bit {
        0 => (0.014, -0.02),
        1 => (0.007, -0.02),
        2 => (0.007, -0.02),
        3 => (0.0, -0.02),
        4 => (-0.007, -0.02),
        5 => (-0.007, -0.02),
        _ => (-0.014, -0.02),
    };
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
    if look.length_squared() < 0.5 {
        return Quat::IDENTITY;
    }
    // A shortest-arc rotation becomes unstable near +Z and can invert camera up.
    let aimed = Transform::IDENTITY.looking_to(look, Vec3::Y).rotation;
    Quat::from_axis_angle(look, roll) * aimed
}

fn camo(name: &str) -> Color {
    match name {
        "night_ops" => Color::srgb(0.55, 0.61, 0.68),
        "sand" => Color::srgb(0.98, 0.82, 0.57),
        "amber_hex" => Color::srgb(0.98, 0.64, 0.23),
        _ => Color::srgb(0.78, 0.81, 0.84),
    }
}

pub(crate) fn animate(
    game: Res<Game>,
    mut feel: ResMut<Feel>,
    latch: Res<Latch>,
    time: Res<Time>,
    mut rig: Query<&mut Transform, With<PlayerRig>>,
    mut world_cam: Query<&mut Projection, With<WorldCamera>>,
    mut view_root: Query<&mut Transform, (With<ViewmodelRoot>, Without<PlayerRig>)>,
    mut weapons: Query<(&WeaponView, &mut Visibility), Without<AmmoSeg>>,
    mut segments: Query<(&AmmoSeg, &WeaponView, &mut Visibility), Without<ViewmodelRoot>>,
) {
    let dt = time.delta_secs().min(0.05);
    let sim = &game.sim;
    feel.since_shot += dt;
    if !game.fx.shots.is_empty() {
        let kick = sim
            .weapons
            .get(sim.active)
            .map(|w| w.recoil_pitch)
            .unwrap_or(0.01);
        let yaw = sim
            .weapons
            .get(sim.active)
            .map(|w| w.recoil_yaw)
            .unwrap_or(0.0);
        feel.recoil_rot.vel += Vec3::new(kick * 18.0, yaw * 10.0, 0.0);
        feel.recoil_pos.vel += Vec3::new(0.0, 0.0, 0.6);
        feel.since_shot = 0.0;
    }
    let mouse = feel.mouse;
    feel.sway.tick(
        Vec3::new(-mouse.x * 0.015, mouse.y * 0.012, 0.0),
        90.0,
        12.0,
        dt,
    );
    feel.mouse = Vec2::ZERO;
    feel.recoil_pos.tick(Vec3::ZERO, 70.0, 11.0, dt);
    feel.recoil_rot.tick(Vec3::ZERO, 55.0, 9.0, dt);

    let speed = sim.horizontal_speed();
    let moving = if sim.player.grounded {
        speed
    } else {
        speed * 0.25
    };
    let freq = if speed > 7.2 { 12.5 } else { 8.5 };
    feel.bob += dt * freq * (moving / 5.0).clamp(0.0, 2.2);
    let amp = (0.004 + moving * 0.0011) * (1.0 - sim.ads * 0.82);
    let bob = Vec3::new(
        feel.bob.sin() * amp,
        (feel.bob * 2.0).sin() * amp * 0.55,
        0.0,
    );

    let reload_wave = if sim.reload > 0.0 {
        let duration = sim
            .weapons
            .get(sim.active)
            .map(|w| w.reload_seconds)
            .unwrap_or(1.0);
        let u = 1.0 - (sim.reload / duration).clamp(0.0, 1.0);
        (u * std::f32::consts::PI).sin()
    } else {
        0.0
    };
    let cant_target = if sim.is_sliding() && feel.since_shot < 0.28 {
        -0.78
    } else {
        0.0
    };
    feel.cant += (cant_target - feel.cant) * (1.0 - (-dt * 14.0).exp());
    let breath = (time.elapsed_secs() * 1.6).sin() * 0.003 * sim.ads;
    let ads = Vec3::new(-0.1, 0.045, 0.1) * sim.ads;
    let base = Vec3::new(0.16, -0.17, -0.4);
    if let Ok(mut root) = view_root.single_mut() {
        root.translation = base
            + bob
            + feel.sway.value
            + feel.recoil_pos.value
            + ads
            + Vec3::new(0.03, -0.05, 0.05) * reload_wave;
        root.rotation = Quat::from_euler(
            EulerRot::XYZ,
            feel.recoil_rot.value.x + breath + reload_wave * 0.35,
            feel.recoil_rot.value.y,
            feel.recoil_rot.value.z + feel.cant,
        );
    }

    let eye_target = sim.eye_height();
    feel.eye += (eye_target - feel.eye) * (1.0 - (-dt * 16.0).exp());
    let forward = Vec3::new(latch.yaw.sin(), 0.0, latch.yaw.cos());
    let right = forward.cross(Vec3::Y).normalize_or_zero();
    let roll_target = sim.player.wall_normal.dot(right) * 0.52;
    feel.roll += (roll_target - feel.roll) * (1.0 - (-dt * 8.0).exp());
    let slide_roll = if sim.is_sliding() {
        latch.strafe * 0.1
    } else {
        0.0
    };
    let dip = sim.player.mantle_dip;
    if let Ok(mut rig) = rig.single_mut() {
        rig.translation = sim.player.pos + Vec3::Y * (feel.eye - dip * 0.16);
        // Bevy cameras look down local -Z. Aim that axis along the sim look
        // vector so yaw 0 faces the gauntlet (+Z), matching shots and movement.
        rig.rotation = aim_rotation(latch.yaw, latch.pitch - dip * 0.2, feel.roll + slide_roll);
    }
    if let Ok(mut projection) = world_cam.single_mut() {
        if let Projection::Perspective(perspective) = projection.as_mut() {
            let kick = (speed - kinetic_sim::SPRINT_SPEED).max(0.0) * 0.45;
            let base_fov = game.settings.fov_degrees + kick;
            let zoomed = base_fov * (1.0 - 0.28 * sim.ads);
            perspective.fov = zoomed.to_radians();
        }
    }

    let active = sim.active;
    for (weapon, mut visibility) in &mut weapons {
        *visibility = if weapon.index == active {
            Visibility::Inherited
        } else {
            Visibility::Hidden
        };
    }
    let mag = sim.guns.get(active).map(|gun| gun.mag).unwrap_or(0);
    for (seg, weapon, mut visibility) in &mut segments {
        if weapon.index != active {
            *visibility = Visibility::Hidden;
            continue;
        }
        let value = if seg.digit == 0 { mag / 10 } else { mag % 10 };
        let on = mag >= 10 || seg.digit == 1;
        let lit = on && DIGITS[(value as usize).min(9)][seg.bit as usize];
        *visibility = if lit {
            Visibility::Inherited
        } else {
            Visibility::Hidden
        };
    }
}

pub fn capture_mouse(
    mut feel: Option<ResMut<Feel>>,
    mouse: Res<bevy::input::mouse::AccumulatedMouseMotion>,
) {
    if let Some(feel) = feel.as_mut() {
        feel.mouse += mouse.delta;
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
}
