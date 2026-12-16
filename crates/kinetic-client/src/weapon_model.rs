//! Mechanical viewmodel kit. All four attachment mounts retain authored offsets.

use bevy::camera::visibility::RenderLayers;
use bevy::prelude::*;
use kinetic_protocol::{WeaponDef, WeaponKind};

use crate::surface::{MeshCache, Surfaces};
use crate::viewmodel::{MagMount, Socket};
use crate::world::VIEW_LAYER;

/// Builds a mechanical viewmodel kit based on weapon definition and type.
pub fn build(
    commands: &mut Commands,
    meshes: &mut Assets<Mesh>,
    surfaces: &Surfaces,
    body: Handle<StandardMaterial>,
    root: Entity,
    weapon: &WeaponDef,
    index: usize,
) {
    let mut cache = MeshCache::default();
    let mut tube_mesh = Cylinder::new(1.0, 1.0).mesh().resolution(16).build();
    tube_mesh.generate_tangents().expect("barrel tangents");
    let tube = meshes.add(tube_mesh);
    let mut ring_mesh = Torus::new(0.75, 1.0)
        .mesh()
        .major_resolution(20)
        .minor_resolution(6)
        .build();
    ring_mesh.generate_tangents().expect("ring tangents");
    let ring = meshes.add(ring_mesh);
    let mut kit = Gun {
        commands,
        meshes,
        cache: &mut cache,
        parent: root,
        tube,
        ring,
    };
    let steel = &surfaces.gunmetal;
    let polymer = &surfaces.polymer;
    let black = &surfaces.steel;
    let light = &surfaces.cyan;
    let pistol = weapon.id.contains("pistol");
    // Checks if the weapon is a pistol by looking for "pistol" in its ID.
    let grenade = weapon.kind == WeaponKind::Projectile;
    if grenade {
        // Ribbed impulse canister, armored end caps, pull ring, safety spoon.
        kit.cylinder(Vec3::ZERO, 0.057, 0.13, polymer, Quat::IDENTITY);
        for y in [-0.06, 0.06] {
            kit.cylinder(Vec3::new(0.0, y, 0.0), 0.061, 0.018, steel, Quat::IDENTITY);
            kit.hoop(
                Vec3::new(0.0, y * 0.8, 0.0),
                0.059,
                &surfaces.amber,
                Quat::IDENTITY,
            );
        }
        for i in 0..8 {
            let a = i as f32 * std::f32::consts::TAU / 8.0;
            kit.block(
                Vec3::new(a.cos() * 0.052, 0.0, a.sin() * 0.052),
                Vec3::new(0.018, 0.085, 0.018),
                &body,
                Quat::from_rotation_y(-a),
            );
        }
        kit.block(
            Vec3::new(0.0, 0.088, 0.0),
            Vec3::new(0.045, 0.028, 0.05),
            steel,
            Quat::IDENTITY,
        );
        kit.block(
            Vec3::new(0.047, 0.045, 0.0),
            Vec3::new(0.014, 0.11, 0.023),
            steel,
            Quat::from_rotation_z(0.15),
        );
        kit.hoop(
            Vec3::new(-0.04, 0.09, 0.0),
            0.025,
            steel,
            Quat::from_rotation_x(std::f32::consts::FRAC_PI_2),
        );
    } else {
        // Checks if the weapon is a carbine by looking for "carbine" in its ID.
        let carbine = weapon.id.contains("carbine");
        let receiver_len = if pistol {
            0.18
        } else if carbine {
            0.32
        } else {
            0.25
        };
        // Determines the length of the receiver based on the type of weapon.
        let front = if pistol {
            -0.20
        } else if carbine {
            -0.43
        } else {
            -0.28
        };
        kit.block(
            Vec3::new(0.0, 0.0, -0.025),
            Vec3::new(0.087, 0.09, receiver_len),
            &body,
            Quat::IDENTITY,
        );
        kit.block(
            Vec3::new(0.0, -0.043, -0.02),
            Vec3::new(0.074, 0.035, receiver_len * 0.85),
            polymer,
            Quat::IDENTITY,
        );
        // Ejection port, charging handle and contrasting receiver cover.
        kit.block(
            Vec3::new(0.044, 0.013, -0.04),
            Vec3::new(0.004, 0.027, 0.063),
            black,
            Quat::IDENTITY,
        );
        kit.block(
            Vec3::new(0.048, 0.012, -0.053),
            Vec3::new(0.006, 0.009, 0.039),
            steel,
            Quat::IDENTITY,
        );
        kit.block(
            Vec3::new(-0.056, 0.027, -0.02),
            Vec3::new(0.031, 0.014, 0.025),
            steel,
            Quat::IDENTITY,
        );
        // Grip has a canted palm swell, lower heel and molded finger grooves.
        kit.block(
            Vec3::new(0.0, -0.11, 0.055),
            Vec3::new(0.055, 0.14, 0.069),
            polymer,
            Quat::from_rotation_x(-0.23),
        );
        kit.block(
            Vec3::new(0.0, -0.175, 0.073),
            Vec3::new(0.063, 0.017, 0.079),
            steel,
            Quat::IDENTITY,
        );
        for y in [-0.08, -0.10, -0.12, -0.14] {
            kit.block(
                Vec3::new(0.0, y, 0.012),
                Vec3::new(0.057, 0.006, 0.015),
                black,
                Quat::from_rotation_x(-0.23),
            );
        }
        // Open trigger guard, with a visibly separate curved trigger tongue.
        kit.block(
            Vec3::new(0.0, -0.115, -0.035),
            Vec3::new(0.042, 0.012, 0.08),
            steel,
            Quat::IDENTITY,
        );
        kit.block(
            Vec3::new(0.0, -0.087, -0.075),
            Vec3::new(0.042, 0.064, 0.012),
            steel,
            Quat::from_rotation_x(0.2),
        );
        kit.block(
            Vec3::new(0.0, -0.078, -0.024),
            Vec3::new(0.009, 0.048, 0.012),
            steel,
            Quat::from_rotation_x(-0.3),
        );
        // Retrieves the muzzle offset from the weapon definition.
        let muzzle = Vec3::from_array(weapon.muzzle_offset);
        kit.cylinder(
            Vec3::new(0.0, muzzle.y, (front + muzzle.z) * 0.5),
            0.014,
            (front - muzzle.z).abs() + 0.05,
            steel,
            Quat::from_rotation_x(std::f32::consts::FRAC_PI_2),
        );
        if !pistol {
            // Vented fore-end and discrete top rail teeth.
            kit.block(
                Vec3::new(0.0, 0.0, front + 0.065),
                Vec3::new(0.081, 0.079, 0.17),
                polymer,
                Quat::IDENTITY,
            );
            for i in 0..6 {
                let z = front + 0.01 + i as f32 * 0.024;
                for x in [-0.042, 0.042] {
                    kit.block(
                        Vec3::new(x, 0.01, z),
                        Vec3::new(0.005, 0.029, 0.013),
                        black,
                        Quat::from_rotation_x(-0.2),
                    );
                }
            }
            for i in 0..13 {
                kit.block(
                    Vec3::new(0.0, 0.052, 0.07 - i as f32 * 0.026),
                    Vec3::new(0.043, 0.012, 0.012),
                    steel,
                    Quat::IDENTITY,
                );
            }
            // Skeleton stock has two struts, cheek riser and a rubber butt pad.
            for x in [-0.03, 0.03] {
                kit.block(
                    Vec3::new(x, 0.0, 0.205),
                    Vec3::new(0.013, 0.023, 0.19),
                    steel,
                    Quat::IDENTITY,
                );
            }
            kit.block(
                Vec3::new(0.0, 0.026, 0.18),
                Vec3::new(0.063, 0.027, 0.11),
                polymer,
                Quat::IDENTITY,
            );
            kit.block(
                Vec3::new(0.0, -0.025, 0.29),
                Vec3::new(0.072, 0.12, 0.025),
                polymer,
                Quat::from_rotation_x(-0.1),
            );
            // Forward sight ears frame an open aiming notch.
            for x in [-0.025, 0.025] {
                kit.block(
                    Vec3::new(x, 0.067, front),
                    Vec3::new(0.009, 0.045, 0.023),
                    steel,
                    Quat::IDENTITY,
                );
            }
        } else {
            // Machined pistol slide, rear serrations and low-profile iron sights.
            kit.block(
                Vec3::new(0.0, 0.047, -0.06),
                Vec3::new(0.075, 0.032, 0.22),
                steel,
                Quat::IDENTITY,
            );
            for i in 0..6 {
                for x in [-0.04, 0.04] {
                    kit.block(
                        Vec3::new(x, 0.036, 0.025 - i as f32 * 0.009),
                        Vec3::new(0.004, 0.03, 0.003),
                        black,
                        Quat::from_rotation_x(-0.2),
                    );
                }
            }
            kit.block(
                Vec3::new(0.0, 0.073, -0.15),
                Vec3::new(0.009, 0.017, 0.016),
                light,
                Quat::IDENTITY,
            );
        }
        // Flush fasteners and a mechanical selector, no decorative glow on grips.
        for x in [-0.046, 0.046] {
            for z in [-0.1, 0.055] {
                kit.cylinder(
                    Vec3::new(x, -0.016, z),
                    0.006,
                    0.004,
                    steel,
                    Quat::from_rotation_z(std::f32::consts::FRAC_PI_2),
                );
            }
        }
        kit.block(
            Vec3::new(-0.05, -0.025, 0.035),
            Vec3::new(0.009, 0.01, 0.03),
            steel,
            Quat::from_rotation_x(0.5),
        );
    }
    kit.block(
        Vec3::new(-0.048, 0.035, 0.11),
        Vec3::new(0.045, 0.10, 0.095),
        steel,
        Quat::IDENTITY,
    );
    // Recessed readout plate sits behind the existing dynamic seven-segment digits.
    kit.block(
        Vec3::new(-0.077, 0.08, 0.159),
        Vec3::new(0.065, 0.048, 0.012),
        black,
        Quat::IDENTITY,
    );
    kit.block(
        Vec3::new(-0.077, 0.08, 0.166),
        Vec3::new(0.055, 0.038, 0.003),
        polymer,
        Quat::IDENTITY,
    );

    // Iterates over predefined socket positions and offsets for attaching parts.
    for (socket, offset) in [
        (Socket::Muzzle, weapon.muzzle_offset),
        (Socket::Optic, weapon.optic_offset),
        (Socket::Underbarrel, weapon.underbarrel_offset),
        (Socket::Magazine, weapon.magazine_offset),
    ] {
        let mount = kit
            .commands
            .spawn((
                socket,
                Transform::from_translation(Vec3::from_array(offset)),
                Visibility::default(),
            ))
            .id();
        // Checks if the current socket is the magazine to add specific properties.
        if matches!(socket, Socket::Magazine) {
            kit.commands.entity(mount).insert(MagMount {
                index,
                base: Vec3::from_array(offset),
            });
        }
        kit.commands.entity(root).add_child(mount);
        kit.parent = mount;
        if grenade {
            continue;
        }
        // Matches the socket type to create corresponding visual components.
        match socket {
            Socket::Muzzle => {
                kit.cylinder(
                    Vec3::Z * 0.022,
                    0.022,
                    0.05,
                    steel,
                    Quat::from_rotation_x(std::f32::consts::FRAC_PI_2),
                );
                kit.cylinder(
                    Vec3::new(0.0, 0.0, -0.004),
                    0.013,
                    0.003,
                    black,
                    Quat::from_rotation_x(std::f32::consts::FRAC_PI_2),
                );
                kit.hoop(
                    Vec3::new(0.0, 0.0, -0.006),
                    0.022,
                    steel,
                    Quat::from_rotation_x(std::f32::consts::FRAC_PI_2),
                );
            }
            Socket::Optic => {
                kit.block(
                    Vec3::Y * 0.009,
                    Vec3::new(0.055, 0.018, 0.075),
                    steel,
                    Quat::IDENTITY,
                );
                if pistol {
                    for x in [-0.02, 0.02] {
                        kit.block(
                            Vec3::new(x, 0.031, 0.03),
                            Vec3::new(0.012, 0.025, 0.02),
                            steel,
                            Quat::IDENTITY,
                        );
                    }
                } else {
                    // Open reflex hood, a small emitter rather than an opaque glowing lens.
                    for x in [-0.028, 0.028] {
                        kit.block(
                            Vec3::new(x, 0.045, 0.0),
                            Vec3::new(0.009, 0.064, 0.035),
                            steel,
                            Quat::IDENTITY,
                        );
                    }
                    kit.block(
                        Vec3::new(0.0, 0.075, 0.0),
                        Vec3::new(0.063, 0.009, 0.035),
                        steel,
                        Quat::IDENTITY,
                    );
                    kit.block(
                        Vec3::new(0.0, 0.022, 0.023),
                        Vec3::new(0.005, 0.005, 0.004),
                        light,
                        Quat::IDENTITY,
                    );
                }
            }
            Socket::Underbarrel => {
                kit.block(
                    Vec3::new(0.0, -0.01, 0.0),
                    Vec3::new(0.04, 0.02, 0.07),
                    steel,
                    Quat::IDENTITY,
                );
                if !pistol {
                    kit.block(
                        Vec3::new(0.0, -0.047, -0.02),
                        Vec3::new(0.046, 0.075, 0.053),
                        polymer,
                        Quat::from_rotation_x(-0.3),
                    );
                }
            }
            Socket::Magazine => {
                // Determines the length of the magazine based on whether it's a pistol or not.
                let length = if pistol { 0.09 } else { 0.16 };
                kit.block(
                    Vec3::new(0.0, -length * 0.35, 0.0),
                    Vec3::new(0.045, length, 0.067),
                    polymer,
                    Quat::from_rotation_x(0.14),
                );
                kit.block(
                    Vec3::new(0.0, -length * 0.85, -0.009),
                    Vec3::new(0.055, 0.017, 0.076),
                    steel,
                    Quat::IDENTITY,
                );
                for i in 0..4 {
                    kit.block(
                        Vec3::new(-0.024, -0.015 - i as f32 * 0.023, 0.0),
                        Vec3::new(0.004, 0.008, 0.045),
                        steel,
                        Quat::IDENTITY,
                    );
                }
            }
        }
    }
}

/// Represents a gun with methods for attaching parts.
struct Gun<'a, 'w, 's> {
    commands: &'a mut Commands<'w, 's>,
    meshes: &'a mut Assets<Mesh>,
    cache: &'a mut MeshCache,
    parent: Entity,
    tube: Handle<Mesh>,
    ring: Handle<Mesh>,
}

impl Gun<'_, '_, '_> {
    /// Attaches a mesh to the gun with specified properties.
    fn attach(
        &mut self,
        mesh: Handle<Mesh>,
        position: Vec3,
        scale: Vec3,
        rotation: Quat,
        material: &Handle<StandardMaterial>,
    ) {
        let entity = self
            .commands
            .spawn((
                Mesh3d(mesh),
                MeshMaterial3d(material.clone()),
                Transform::from_translation(position)
                    .with_scale(scale)
                    .with_rotation(rotation),
                RenderLayers::layer(VIEW_LAYER),
            ))
            .id();
        self.commands.entity(self.parent).add_child(entity);
    }

    /// Creates a block-shaped part of the gun.
    fn block(&mut self, p: Vec3, size: Vec3, mat: &Handle<StandardMaterial>, rot: Quat) {
        let mesh = self.cache.panel(self.meshes, size, 0.005, 0.22);
        self.attach(mesh, p, Vec3::ONE, rot, mat);
    }

    /// Creates a cylindrical part of the gun.
    fn cylinder(
        &mut self,
        p: Vec3,
        radius: f32,
        length: f32,
        mat: &Handle<StandardMaterial>,
        rot: Quat,
    ) {
        self.attach(
            self.tube.clone(),
            p,
            Vec3::new(radius, length, radius),
            rot,
            mat,
        );
    }

    /// Creates a ring-shaped part of the gun.
    fn hoop(&mut self, p: Vec3, radius: f32, mat: &Handle<StandardMaterial>, rot: Quat) {
        self.attach(self.ring.clone(), p, Vec3::splat(radius), rot, mat);
    }
}
