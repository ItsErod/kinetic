//! Non-colliding architectural kit, surface wear, wayfinding and tactical targets.
//! All dressing sits outside movement lanes or within existing solid envelopes.

use bevy::camera::visibility::RenderLayers;
use bevy::prelude::*;
use kinetic_protocol::{SurfaceMaterial, TargetDef};

use crate::surface::{beveled_box, MeshCache, Surfaces};
use crate::world::{glam_v, VIEW_LAYER};
use crate::Game;

/// Spawns various architectural elements and tactical targets based on predefined positions and materials.
pub fn spawn(
    mut commands: Commands,
    game: Res<Game>,
    surfaces: Res<Surfaces>,
    mut meshes: ResMut<Assets<Mesh>>,
) {
    let mut cache = MeshCache::default();
    let mut kit = Kit {
        commands: &mut commands,
        meshes: &mut meshes,
        cache: &mut cache,
        surfaces: &surfaces,
    };

    // Monumental exterior ribs remain outside the playable hub slab.
    for z in [-27.0, -15.0, -3.0, 9.0, 23.0] {
        for x in [-29.0, 29.0] {
            kit.block(
                Vec3::new(x, 8.0, z),
                Vec3::new(2.0, 16.0, 2.4),
                &surfaces.concrete,
            );
            kit.block(
                Vec3::new(x, 0.7, z),
                Vec3::new(2.5, 1.4, 2.9),
                &surfaces.steel,
            );
        }
        kit.block(
            Vec3::new(0.0, 16.0, z),
            Vec3::new(60.0, 1.8, 2.4),
            &surfaces.concrete,
        );
        for y in [13.8, 15.0] {
            kit.block(
                Vec3::new(0.0, y, z),
                Vec3::new(56.0, 0.15, 0.24),
                &surfaces.steel,
            );
        }
        for x in (-24..25).step_by(6) {
            kit.beam(
                Vec3::new(x as f32, 13.8, z),
                Vec3::new(x as f32 + 3.0, 15.0, z),
                0.12,
                &surfaces.steel,
            );
            kit.beam(
                Vec3::new(x as f32 + 3.0, 15.0, z),
                Vec3::new(x as f32 + 6.0, 13.8, z),
                0.12,
                &surfaces.steel,
            );
        }
    }
    // Separate roof leaves create actual open skylight slots, with direct shadows.
    for x in [-21.0, 0.0, 21.0] {
        kit.block(
            Vec3::new(x, 16.9, -2.0),
            Vec3::new(13.0, 0.65, 54.0),
            &surfaces.concrete,
        );
        for side in [-1.0, 1.0] {
            kit.block(
                Vec3::new(x + side * 6.45, 16.55, -2.0),
                Vec3::new(0.08, 0.06, 52.0),
                &surfaces.cyan,
            );
        }
    }
    // Far silhouettes give the open training complex a grounded industrial horizon.
    for i in 0..14 {
        let x = if i % 2 == 0 { -70.0 } else { 70.0 };
        let z = -70.0 + i as f32 * 35.0;
        let h = 15.0 + (i % 4) as f32 * 9.0;
        kit.block(
            Vec3::new(x, h * 0.5 - 6.0, z),
            Vec3::new(18.0, h, 22.0),
            &surfaces.concrete,
        );
        kit.block(
            Vec3::new(x, h - 4.5, z),
            Vec3::new(13.0, 3.0, 17.0),
            &surfaces.steel,
        );
    }
    for (p, label, number) in [
        (Vec3::new(-16.0, 4.6, -24.7), "LIVE FIRE / RANGE", "01"),
        (Vec3::new(16.4, 6.3, 12.6), "MOBILITY / PARKOUR", "02"),
        (Vec3::new(0.0, 5.1, 20.0), "KINETIC / GAUNTLET", "03"),
    ] {
        // Calculates the rotation angle for signs based on their position.
        let yaw = if p.z < 0.0 { 0.0 } else { std::f32::consts::PI };
        kit.sign(p, Vec2::new(6.4, 1.0), label, yaw);
        kit.stencil(p + Vec3::Y * 1.25, number, 0.7, yaw);
    }
    // Gate framing encloses the original trigger without narrowing it.
    for x in [-2.7, 2.7] {
        kit.block(
            Vec3::new(x, 2.2, 20.0),
            Vec3::new(0.55, 4.4, 0.8),
            &surfaces.gunmetal,
        );
        kit.block(
            Vec3::new(x, 0.22, 20.0),
            Vec3::new(0.9, 0.44, 1.0),
            &surfaces.concrete,
        );
        kit.block(
            Vec3::new(x, 2.2, 19.58),
            Vec3::new(0.12, 3.6, 0.04),
            &surfaces.cyan,
        );
    }
    kit.block(
        Vec3::new(0.0, 4.25, 20.0),
        Vec3::new(5.8, 0.55, 0.8),
        &surfaces.gunmetal,
    );
    kit.block(
        Vec3::new(0.0, 3.95, 19.58),
        Vec3::new(4.7, 0.07, 0.04),
        &surfaces.cyan,
    );
    kit.fixture(Vec3::new(0.0, 4.0, 20.0), false);
    for p in [
        Vec3::new(-16.0, 8.0, -17.0),
        Vec3::new(16.0, 9.0, 3.0),
        Vec3::new(6.0, 5.0, 8.5),
        Vec3::new(-4.0, 9.0, 4.0),
    ] {
        kit.fixture(p, true);
    }

    // Outboard gauntlet ribs leave walls, grapple anchors, and jump arcs intact.
    for z in (32..357).step_by(24) {
        let z = z as f32;
        for x in [-7.0, 7.0] {
            kit.block(
                Vec3::new(x, 6.0, z),
                Vec3::new(1.1, 16.0, 1.6),
                &surfaces.concrete,
            );
        }
        kit.block(
            Vec3::new(0.0, 14.2, z),
            Vec3::new(15.0, 0.9, 1.6),
            &surfaces.concrete,
        );
        kit.block(
            Vec3::new(0.0, 13.4, z),
            Vec3::new(13.0, 0.18, 0.32),
            &surfaces.steel,
        );
        for x in [-4.5, 4.5] {
            kit.beam(
                Vec3::new(x, 13.3, z),
                Vec3::new(x * 0.5, 14.0, z),
                0.14,
                &surfaces.steel,
            );
        }
        if (z as i32 - 32) % 48 == 0 {
            kit.fixture(Vec3::new(0.0, 12.8, z), true);
        }
    }

    // Wall panels are set 8 mm into the original faces and protrude only 4 mm.
    for solid in &game.map.solids {
        let min = glam_v(solid.min);
        let max = glam_v(solid.max);
        let size = max - min;
        if solid.material != SurfaceMaterial::Concrete
            || size.x > 0.7
            || size.y < 2.0
            || size.z < 10.0
        {
            continue;
        }
        let count = (size.z / 3.0).floor() as i32;
        for side in [-1.0, 1.0] {
            let x = if side < 0.0 { min.x } else { max.x };
            for i in 0..count {
                let z = min.z + 1.5 + i as f32 * 3.0;
                let y = min.y.max(0.0) + 1.35;
                kit.block(
                    Vec3::new(x, y, z),
                    Vec3::new(0.008, 2.45_f32.min(size.y - 0.1), 2.86),
                    &surfaces.grip,
                );
                for dy in [-1.0, 1.0] {
                    kit.block(
                        Vec3::new(x + side * 0.007, y + dy, z),
                        Vec3::new(0.008, 0.035, 2.65),
                        &surfaces.cyan,
                    );
                }
                // Short broken boot arcs, intentionally restrained on the runnable face.
                for n in 0..3 {
                    let position = Vec3::new(
                        x + side * 0.009,
                        y - 0.25 + n as f32 * 0.16,
                        z - 0.55 + n as f32 * 0.37,
                    );
                    let mark = kit.block(position, Vec3::new(0.006, 0.065, 0.26), &surfaces.grime);
                    kit.commands.entity(mark).insert(
                        Transform::from_translation(position)
                            .with_rotation(Quat::from_rotation_x(-0.25)),
                    );
                }
            }
        }
    }
    // Range lane paint and measured ticks stay flush to the slab.
    for (lane, x) in [-20.6, -16.4, -12.2].into_iter().enumerate() {
        for z in [-10.0, -15.0, -20.0] {
            kit.block(
                Vec3::new(x, 0.006, z),
                Vec3::new(2.8, 0.008, 0.06),
                &surfaces.paint,
            );
        }
        for side in [-1.0, 1.0] {
            kit.block(
                Vec3::new(x + side * 1.6, 0.006, -16.0),
                Vec3::new(0.045, 0.008, 15.0),
                &surfaces.paint,
            );
        }
        kit.stencil(
            Vec3::new(x, 2.8, -23.78),
            &format!("0{}", lane + 1),
            0.5,
            0.0,
        );
        // Grouped impact scars across the steel backstop.
        for i in 0..18 {
            let dx = ((i * 17 % 19) as f32 / 19.0 - 0.5) * 1.6;
            let y = 0.5 + (i * 7 % 17) as f32 * 0.13;
            kit.block(
                Vec3::new(x + dx, y, -23.785),
                Vec3::new(0.035, 0.028, 0.035),
                &surfaces.grime,
            );
        }
    }
    for (z, label) in [
        (92.0, "WALL RUN"),
        (160.0, "SLIDE"),
        (242.0, "GRAPPLE"),
        (278.0, "VAULT"),
        (346.0, "FINISH"),
    ] {
        kit.sign(
            Vec3::new(0.0, 10.5, z),
            Vec2::new(4.2, 0.75),
            label,
            std::f32::consts::PI,
        );
    }
    // Workshop furniture detail stays inside the already collidable bench/locker.
    for x in [5.0, 5.7, 6.4, 7.1] {
        kit.block(
            Vec3::new(x, 0.6, 7.19),
            Vec3::new(0.58, 0.5, 0.025),
            &surfaces.gunmetal,
        );
        kit.block(
            Vec3::new(x, 0.75, 7.17),
            Vec3::new(0.22, 0.035, 0.03),
            &surfaces.paint,
        );
    }
    kit.sign(
        Vec3::new(6.1, 1.48, 8.4),
        Vec2::new(2.6, 0.5),
        "SAFE / ARMORY",
        std::f32::consts::PI,
    );
    kit.sign(
        Vec3::new(8.85, 2.7, 8.4),
        Vec2::new(2.3, 0.5),
        "EQUIPMENT / 04",
        std::f32::consts::PI,
    );
    for x in [8.4, 8.85, 9.3] {
        kit.block(
            Vec3::new(x, 1.25, 6.99),
            Vec3::new(0.025, 1.8, 0.025),
            &surfaces.gunmetal,
        );
        kit.block(
            Vec3::new(x + 0.13, 1.3, 6.97),
            Vec3::new(0.03, 0.2, 0.035),
            &surfaces.cyan,
        );
    }
}

/// Holds references to game resources and commands for constructing entities.
struct Kit<'a, 'w, 's> {
    commands: &'a mut Commands<'w, 's>,
    meshes: &'a mut Assets<Mesh>,
    cache: &'a mut MeshCache,
    surfaces: &'a Surfaces,
}

impl Kit<'_, '_, '_> {
    /// Creates a block entity with specified position, size, and material.
    fn block(&mut self, position: Vec3, size: Vec3, material: &Handle<StandardMaterial>) -> Entity {
        self.commands
            .spawn((
                Mesh3d(self.cache.panel(self.meshes, size, 0.065, 2.0)),
                MeshMaterial3d(material.clone()),
                Transform::from_translation(position),
            ))
            .id()
    }

    /// Creates a beam entity between two points with given width and material.
    fn beam(&mut self, a: Vec3, b: Vec3, width: f32, material: &Handle<StandardMaterial>) {
        let delta = b - a;
        // Calculates the midpoint between two points for beam placement.
        let entity = self.block(
            (a + b) * 0.5,
            Vec3::new(width, delta.length(), width),
            material,
        );
        self.commands.entity(entity).insert(
            Transform::from_translation((a + b) * 0.5)
                .with_rotation(Quat::from_rotation_arc(Vec3::Y, delta.normalize())),
        );
    }

    /// Constructs a fixture entity at the specified position with optional warm lighting.
    fn fixture(&mut self, position: Vec3, warm: bool) {
        self.block(
            position + Vec3::Y * 0.12,
            Vec3::new(2.1, 0.25, 0.55),
            &self.surfaces.steel.clone(),
        );
        // Selects different materials based on whether the fixture is warm or not.
        let mat = if warm {
            &self.surfaces.amber
        } else {
            &self.surfaces.cyan
        }
        .clone();
        self.block(position, Vec3::new(1.7, 0.045, 0.32), &mat);
        self.commands.spawn((
            PointLight {
                color: if warm {
                    Color::srgb(1.0, 0.64, 0.30)
                } else {
                    Color::srgb(0.35, 0.85, 1.0)
                },
                intensity: if warm { 80_000.0 } else { 8_000.0 },
                range: if warm { 18.0 } else { 8.0 },
                radius: 0.4,
                shadow_maps_enabled: false,
                ..default()
            },
            Transform::from_translation(position - Vec3::Y * 0.18),
            RenderLayers::from_layers(&[0, VIEW_LAYER]),
        ));
    }

    /// Creates a sign entity with text label at the specified position and orientation.
    fn sign(&mut self, position: Vec3, size: Vec2, label: &str, yaw: f32) {
        // Calculates the rotation quaternion from yaw.
        let rot = Quat::from_rotation_y(yaw);
        let board = self.block(
            position,
            Vec3::new(size.x, size.y, 0.12),
            &self.surfaces.steel.clone(),
        );
        self.commands
            .entity(board)
            .insert(Transform::from_translation(position).with_rotation(rot));
        // Calculates the height of the stencil text.
        let height = (size.x * 0.88 / (label.len() as f32 * 6.0) * 7.0).min(size.y * 0.55);
        self.stencil(position + rot * Vec3::Z * 0.069, label, height, yaw);
        let strip = self.block(
            position - Vec3::Y * (size.y * 0.5 - 0.04) + rot * Vec3::Z * 0.065,
            Vec3::new(size.x * 0.9, 0.025, 0.015),
            &self.surfaces.amber.clone(),
        );
        self.commands.entity(strip).insert(
            Transform::from_translation(
                position - Vec3::Y * (size.y * 0.5 - 0.04) + rot * Vec3::Z * 0.065,
            )
            .with_rotation(rot),
        );
    }

    /// Renders a stencil of digits or characters on a surface at the given position.
    fn stencil(&mut self, position: Vec3, number: &str, height: f32, yaw: f32) {
        const DIGITS: [[u8; 7]; 10] = [
            [14, 17, 19, 21, 25, 17, 14],
            [4, 12, 4, 4, 4, 4, 14],
            [14, 17, 1, 2, 4, 8, 31],
            [30, 1, 1, 14, 1, 1, 30],
            [2, 6, 10, 18, 31, 2, 2],
            [31, 16, 16, 30, 1, 1, 30],
            [14, 16, 16, 30, 17, 17, 14],
            [31, 1, 2, 4, 8, 8, 8],
            [14, 17, 17, 14, 17, 17, 14],
            [14, 17, 17, 15, 1, 1, 14],
        ];
        // Calculates the cell size for each digit segment.
        let cell = height / 7.0;
        let mut mesh: Option<Mesh> = None;
        // Initializes an optional mesh for building the stencil.
        for (i, digit) in number.bytes().enumerate() {
            let glyph = match digit {
                b'0'..=b'9' => DIGITS[(digit - b'0') as usize],
                b'A' => [14, 17, 17, 31, 17, 17, 17],
                b'B' => [30, 17, 17, 30, 17, 17, 30],
                b'C' => [14, 17, 16, 16, 16, 17, 14],
                b'D' => [30, 17, 17, 17, 17, 17, 30],
                b'E' => [31, 16, 16, 30, 16, 16, 31],
                b'F' => [31, 16, 16, 30, 16, 16, 16],
                b'G' => [14, 17, 16, 23, 17, 17, 15],
                b'H' => [17, 17, 17, 31, 17, 17, 17],
                b'I' => [14, 4, 4, 4, 4, 4, 14],
                b'J' => [7, 2, 2, 2, 2, 18, 12],
                b'K' => [17, 18, 20, 24, 20, 18, 17],
                b'L' => [16, 16, 16, 16, 16, 16, 31],
                b'M' => [17, 27, 21, 21, 17, 17, 17],
                b'N' => [17, 25, 25, 21, 19, 19, 17],
                b'O' => [14, 17, 17, 17, 17, 17, 14],
                b'P' => [30, 17, 17, 30, 16, 16, 16],
                b'Q' => [14, 17, 17, 17, 21, 18, 13],
                b'R' => [30, 17, 17, 30, 20, 18, 17],
                b'S' => [15, 16, 16, 14, 1, 1, 30],
                b'T' => [31, 4, 4, 4, 4, 4, 4],
                b'U' => [17, 17, 17, 17, 17, 17, 14],
                b'V' => [17, 17, 17, 17, 17, 10, 4],
                b'W' => [17, 17, 17, 21, 21, 27, 17],
                b'X' => [17, 17, 10, 4, 10, 17, 17],
                b'Y' => [17, 17, 10, 4, 4, 4, 4],
                b'Z' => [31, 1, 2, 4, 8, 16, 31],
                b'/' => [1, 2, 2, 4, 8, 8, 16],
                b'-' => [0, 0, 0, 31, 0, 0, 0],
                _ => [0; 7],
            };
            for (row, bits) in glyph.iter().enumerate() {
                for col in 0..5 {
                    if bits & (1 << (4 - col)) == 0 {
                        continue;
                    }
                    let pixel = beveled_box(Vec3::new(cell * 0.86, cell * 0.92, 0.008), 0.001, 2.0)
                        .translated_by(Vec3::new(
                            (i as f32 * 6.0 + col as f32 - number.len() as f32 * 3.0) * cell,
                            (3.0 - row as f32) * cell,
                            0.0,
                        ));
                    if let Some(mesh) = &mut mesh {
                        mesh.merge(&pixel).expect("stencil mesh");
                    } else {
                        mesh = Some(pixel);
                    }
                }
            }
        }
        if let Some(mesh) = mesh {
            self.commands.spawn((
                Mesh3d(self.meshes.add(mesh)),
                MeshMaterial3d(self.surfaces.paint.clone()),
                Transform::from_translation(position).with_rotation(Quat::from_rotation_y(yaw)),
            ));
        }
    }
}

/// Spawns a target entity based on definition, including body and head parts.
pub fn target(
    commands: &mut Commands,
    meshes: &mut Assets<Mesh>,
    cache: &mut MeshCache,
    surfaces: &Surfaces,
    root: Entity,
    def: &TargetDef,
) {
    // Static range holograms are blue. Required course/ambush threats are red.
    // Both remain shootable practice targets, there is no new team gameplay rule.
    let friendly = def.id.starts_with("range_");
    let armor = if friendly {
        &surfaces.blue_armor
    } else {
        &surfaces.red_armor
    };
    let light = if friendly {
        &surfaces.blue
    } else {
        &surfaces.red
    };
    let center = (glam_v(def.body_min) + glam_v(def.body_max)) * 0.5;
    let body = glam_v(def.body_max) - glam_v(def.body_min);
    let head = glam_v(def.head_max) - glam_v(def.head_min);
    let head_pos = (glam_v(def.head_min) + glam_v(def.head_max)) * 0.5 - center;
    let mut part = |position: Vec3, size: Vec3, material: &Handle<StandardMaterial>| {
        let child = commands
            .spawn((
                Mesh3d(cache.panel(meshes, size, 0.04, 0.7)),
                MeshMaterial3d(material.clone()),
                Transform::from_translation(position),
            ))
            .id();
        commands.entity(root).add_child(child);
    };
    // Armor fits inside authoritative body/head bounds, preserving hit readability.
    part(Vec3::ZERO, body, &surfaces.polymer);
    part(head_pos, head, armor);
    for side in [-1.0, 1.0] {
        part(
            Vec3::new(side * body.x * 0.34, body.y * 0.26, 0.0),
            Vec3::new(body.x * 0.3, body.y * 0.28, body.z * 0.98),
            armor,
        );
        for front in [-1.0, 1.0] {
            part(
                Vec3::new(side * 0.105, 0.05, front * (body.z * 0.5 + 0.005)),
                Vec3::new(0.18, 0.35, 0.025),
                armor,
            );
            part(
                Vec3::new(side * 0.19, 0.19, front * (body.z * 0.5 + 0.024)),
                Vec3::new(0.035, 0.16, 0.012),
                light,
            );
            for y in [-0.25, -0.15] {
                part(
                    Vec3::new(side * 0.1, y, front * (body.z * 0.5 + 0.01)),
                    Vec3::new(0.14, 0.075, 0.025),
                    &surfaces.gunmetal,
                );
            }
        }
    }
    for front in [-1.0, 1.0] {
        part(
            head_pos + Vec3::new(0.0, 0.025, front * head.z * 0.5),
            Vec3::new(head.x * 0.82, 0.065, 0.018),
            light,
        );
        part(
            Vec3::new(0.0, 0.0, front * (body.z * 0.5 + 0.025)),
            Vec3::new(0.035, 0.21, 0.012),
            light,
        );
    }
}
