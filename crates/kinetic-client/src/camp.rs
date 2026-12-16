//! Kestrel forward camp outside Blackwater Ridge. Non-colliding dressing only.
//! Every faction color comes from CampPalette so Bastion is a palette swap.
use bevy::asset::RenderAssetUsages;
use bevy::camera::visibility::RenderLayers;
use bevy::image::{ImageAddressMode, ImageSampler, ImageSamplerDescriptor};
use bevy::light::{FogVolume, NotShadowCaster, VolumetricLight};
use bevy::math::Affine2;
use bevy::prelude::*;
use bevy::render::render_resource::{Extent3d, TextureDimension, TextureFormat};

use crate::surface::Surfaces;
use crate::world::VIEW_LAYER;

/// Which corp owns the camp.
#[allow(dead_code)] // Bastion is selected by a future corp picker.
#[derive(Clone, Copy, PartialEq, Eq, Debug)]
pub enum Corp {
    Kestrel,
    Bastion,
}

/// Faction colors for the camp. Bastion is a pure palette swap of Kestrel.
#[derive(Clone, Copy, Debug)]
pub struct CampPalette {
    pub primary: Color,
    pub glow: LinearRgba,
    pub accent: Color,
}

impl CampPalette {
    /// Returns the CampPalette for a given Corp.
    pub fn for_corp(corp: Corp) -> Self {
        match corp {
            Corp::Kestrel => Self {
                primary: Color::srgb(0.55, 0.07, 0.05),
                glow: LinearRgba::rgb(18.0, 1.4, 0.8),
                accent: Color::srgb(1.0, 0.32, 0.18),
            },
            Corp::Bastion => Self {
                primary: Color::srgb(0.05, 0.14, 0.55),
                glow: LinearRgba::rgb(0.9, 3.5, 18.0),
                accent: Color::srgb(0.30, 0.65, 1.0),
            },
        }
    }
}

/// The corp shown in this build of the hub.
pub const ACTIVE_CORP: Corp = Corp::Kestrel;
/// Blackwater Ridge base wall, looming past the end of the gauntlet.
#[allow(dead_code)]
pub const BASE_WALL_Z: f32 = 320.0;

#[allow(dead_code)]
pub struct CampKit<'a, 'w, 's> {
    pub commands: &'a mut Commands<'w, 's>,
    pub meshes: &'a mut Assets<Mesh>,
    pub materials: &'a mut Assets<StandardMaterial>,
    pub images: &'a mut Assets<Image>,
    pub surfaces: &'a Surfaces,
    pub assets: &'a AssetServer,
    pub palette: CampPalette,
}

impl CampKit<'_, '_, '_> {
    /// Spawns a non-colliding glTF scene with its authored PBR materials.
    pub fn model(&mut self, path: &'static str, position: Vec3, yaw: f32, scale: f32) {
        self.commands.spawn((
            WorldAssetRoot(self.assets.load(GltfAssetLabel::Scene(0).from_asset(path))),
            Transform::from_translation(position)
                .with_rotation(Quat::from_rotation_y(yaw))
                .with_scale(Vec3::splat(scale)),
        ));
    }

    /// Spawns a box mesh centered at position.
    pub fn cube(
        &mut self,
        position: Vec3,
        size: Vec3,
        material: &Handle<StandardMaterial>,
    ) -> Entity {
        self.commands
            .spawn((
                Mesh3d(self.meshes.add(Cuboid::new(size.x, size.y, size.z))),
                MeshMaterial3d(material.clone()),
                Transform::from_translation(position),
            ))
            .id()
    }

    /// Emissive material in the faction glow color, scaled by strength.
    pub fn glow(&mut self, strength: f32) -> Handle<StandardMaterial> {
        // Stores the faction's glow color in a variable.
        let g = self.palette.glow;
        self.materials.add(StandardMaterial {
            base_color: self.palette.primary,
            emissive: LinearRgba::rgb(g.red * strength, g.green * strength, g.blue * strength),
            ..default()
        })
    }

    /// Point light visible to the world and the view model layer.
    pub fn lamp(&mut self, position: Vec3, color: Color, intensity: f32, range: f32) {
        self.commands.spawn((
            PointLight {
                color,
                intensity,
                range,
                radius: 0.3,
                shadow_maps_enabled: false,
                ..default()
            },
            Transform::from_translation(position),
            RenderLayers::from_layers(&[0, VIEW_LAYER]),
        ));
    }

    /// Shadow casting volumetric spotlight, used for floodlight beams in the fog.
    pub fn flood(&mut self, position: Vec3, target: Vec3, color: Color) {
        self.commands.spawn((
            SpotLight {
                color,
                intensity: 500_000.0,
                range: 60.0,
                radius: 0.3,
                shadow_maps_enabled: true,
                inner_angle: 0.5,
                outer_angle: 0.95,
                ..default()
            },
            VolumetricLight,
            Transform::from_translation(position).looking_at(target, Vec3::Y),
            RenderLayers::from_layers(&[0, VIEW_LAYER]),
        ));
    }
}

/// Spawns the whole forward camp. Each section is its own function.
pub fn spawn(
    mut commands: Commands,
    surfaces: Res<Surfaces>,
    assets: Res<AssetServer>,
    mut meshes: ResMut<Assets<Mesh>>,
    mut materials: ResMut<Assets<StandardMaterial>>,
    mut images: ResMut<Assets<Image>>,
) {
    let mut kit = CampKit {
        commands: &mut commands,
        meshes: &mut meshes,
        materials: &mut materials,
        images: &mut images,
        surfaces: &surfaces,
        assets: &assets,
        palette: CampPalette::for_corp(ACTIVE_CORP),
    };
    spawn_ground(&mut kit);
    spawn_rim_lights(&mut kit);
    spawn_perimeter(&mut kit);
    spawn_tents_and_lights(&mut kit);
    spawn_range_dressing(&mut kit);
    spawn_parkour_dressing(&mut kit);
    spawn_signage(&mut kit);
    spawn_fill_and_practicals(&mut kit);
    spawn_base_wall(&mut kit);
    spawn_drones(&mut kit);
    spawn_rain(&mut kit);
    spawn_puddles(&mut kit);
    spawn_camp_fog(&mut kit);
    spawn_model_props(&mut kit);
}

/// Cool sky bounce and localized work lights keep the training bays readable.
fn spawn_fill_and_practicals(kit: &mut CampKit) {
    // Shadowless sky fill reaches the covered bays without extra shadow maps.
    // No VolumetricLight: this lifts surfaces without brightening the haze.
    kit.commands.spawn((
        DirectionalLight {
            color: Color::srgb(0.64, 0.73, 0.86),
            illuminance: 450.0,
            shadow_maps_enabled: false,
            ..default()
        },
        Transform::from_xyz(-30.0, 60.0, 20.0).looking_at(Vec3::ZERO, Vec3::Y),
        RenderLayers::from_layers(&[0, VIEW_LAYER]),
    ));

    let steel = kit.surfaces.steel.clone();
    let fluorescent = kit.materials.add(StandardMaterial {
        base_color: Color::srgb(0.72, 0.82, 0.9),
        // Restrained fixture emission, the point lights supply the illumination.
        emissive: LinearRgba::rgb(5.0, 6.5, 8.0),
        ..default()
    });
    let cool = Color::srgb(0.72, 0.84, 1.0);
    // One overhead practical per firing lane, spanning firing line to backstop.
    for x in [-21.0_f32, -17.0, -12.2] {
        let position = Vec3::new(x, 5.4, -17.0);
        kit.cube(position, Vec3::new(1.8, 0.16, 0.4), &steel);
        kit.cube(
            position - Vec3::Y * 0.09,
            Vec3::new(1.6, 0.04, 0.32),
            &fluorescent,
        );
        kit.lamp(position - Vec3::Y * 0.3, cool, 65_000.0, 18.0);
    }
    // Pairs above the parkour wall tops wash both sides and the wet floor.
    for x in [14.275_f32, 18.475] {
        for z in [-3.0_f32, 9.0] {
            let position = Vec3::new(x, 5.6, z);
            kit.cube(position, Vec3::new(0.4, 0.16, 1.4), &steel);
            kit.cube(
                position - Vec3::Y * 0.09,
                Vec3::new(0.32, 0.04, 1.2),
                &fluorescent,
            );
            kit.lamp(position - Vec3::Y * 0.3, cool, 24_000.0, 11.0);
        }
    }
}

/// Side and rear light around the spawn approach, shared with the arms layer.
fn spawn_rim_lights(kit: &mut CampKit) {
    for side in [-1.0_f32, 1.0] {
        kit.commands.spawn((
            SpotLight {
                color: kit.palette.primary,
                intensity: 18_000.0,
                range: 18.0,
                radius: 0.25,
                inner_angle: 0.3,
                outer_angle: 0.65,
                shadow_maps_enabled: false,
                ..default()
            },
            Transform::from_xyz(side * 7.0, 3.0, 1.0).looking_at(Vec3::new(0.0, 1.3, 8.0), Vec3::Y),
            RenderLayers::from_layers(&[0, VIEW_LAYER]),
        ));
    }
}

/// Dark wet concrete built from shared textures without changing the shared material.
fn wet_material(kit: &mut CampKit) -> Handle<StandardMaterial> {
    let mut material = kit
        .materials
        .get(&kit.surfaces.concrete)
        .expect("concrete material")
        .clone();
    material.base_color = Color::srgb(0.20, 0.21, 0.23);
    material.perceptual_roughness = 0.38;
    material.metallic = 0.0;
    material.reflectance = 0.7;
    material.uv_transform = bevy::math::Affine2::from_scale(Vec2::splat(30.0));
    kit.materials.add(material)
}

/// Wet concrete apron and hangar overlay. Pieces avoid the gauntlet lane along +Z.
fn spawn_ground(kit: &mut CampKit) {
    let wet = wet_material(kit);
    // (center x, center z, size x, size z)
    let pieces = [
        (-115.0_f32, 60.0_f32, 170.0_f32, 360.0_f32),
        (115.0, 60.0, 170.0, 360.0),
        (0.0, -70.0, 60.0, 80.0),
    ];
    for (x, z, sx, sz) in pieces {
        kit.cube(Vec3::new(x, -0.06, z), Vec3::new(sx, 0.1, sz), &wet);
    }
    // Top at 0.003 m, below the spawn pad and lane paint tops at 0.008 m or higher.
    kit.cube(
        Vec3::new(0.0, 0.0015, -2.0),
        Vec3::new(56.0, 0.003, 52.0),
        &wet,
    );
    // Faction glow strips where the apron meets the hangar slab.
    let strip = kit.glow(0.6);
    for x in [-29.6_f32, 29.6] {
        kit.cube(
            Vec3::new(x, 0.02, -2.0),
            Vec3::new(0.12, 0.04, 52.0),
            &strip,
        );
    }
    let accent = kit.palette.accent;
    kit.lamp(Vec3::new(-31.0, 6.0, 20.0), accent, 60_000.0, 22.0);
    kit.lamp(Vec3::new(31.0, 6.0, 20.0), accent, 60_000.0, 22.0);
}

/// Near mirror puddles on the apron and hangar floor, sharing one mesh and material.
fn spawn_puddles(kit: &mut CampKit) {
    let mirror = kit.materials.add(StandardMaterial {
        base_color: Color::srgb(0.01, 0.012, 0.015),
        perceptual_roughness: 0.03,
        metallic: 0.0,
        reflectance: 0.9,
        ..default()
    });
    let mesh = kit.meshes.add(Cylinder::new(1.0, 0.002));
    let mut seed: u32 = 0xC0FF_EE11;
    let mut next = move || {
        seed ^= seed << 13;
        seed ^= seed >> 17;
        seed ^= seed << 5;
        seed as f32 / u32::MAX as f32
    };
    let mut placed = 0;
    while placed < 90 {
        let x = -90.0 + next() * 180.0;
        let z = -27.0 + next() * 150.0;
        let radius = 0.8 + next() * 2.6;
        let squash = 0.6 + next() * 0.8;
        // Bound the entire rotated ellipse, keeping water on its slab and out of the lane.
        let extent = radius * squash.max(1.0);
        let inside_hangar = x.abs() + extent < 28.0 && z - extent > -28.0 && z + extent < 24.0;
        let apron = x.abs() - extent > 34.0;
        // Skips placing objects that are outside both the hangar and apron areas.
        if !(inside_hangar || apron) {
            continue;
        }
        // Rest on each slab. The hangar puddle tops at 0.005 m stay below floor markings.
        let y = if inside_hangar { 0.004 } else { -0.009 };
        kit.commands.spawn((
            Mesh3d(mesh.clone()),
            MeshMaterial3d(mirror.clone()),
            Transform::from_xyz(x, y, z)
                .with_rotation(Quat::from_rotation_y(next() * std::f32::consts::TAU))
                .with_scale(Vec3::new(radius, 1.0, radius * squash)),
            NotShadowCaster,
        ));
        placed += 1;
    }
}

/// Shipping containers, concrete barriers and sandbag walls ringing the hangar.
fn spawn_perimeter(kit: &mut CampKit) {
    let colors = [
        Color::srgb(0.16, 0.18, 0.13),
        Color::srgb(0.28, 0.12, 0.07),
        Color::srgb(0.20, 0.21, 0.22),
        kit.palette.primary,
    ];
    let mut paints: Vec<Handle<StandardMaterial>> = Vec::new();
    // Creates a normal map texture for the materials used in perimeter structures.
    let ribs = ridge_normal(kit, true, false, 0.7, 8);
    for c in colors {
        paints.push(kit.materials.add(StandardMaterial {
            base_color: c,
            perceptual_roughness: 0.55,
            metallic: 0.6,
            normal_map_texture: Some(ribs.clone()),
            uv_transform: Affine2::from_scale(Vec2::new(30.0, 1.0)),
            ..default()
        }));
    }
    let mut i = 0;
    for side in [-1.0_f32, 1.0] {
        for z in [-22.0_f32, -14.0, -6.0, 2.0, 10.0, 18.0] {
            let x = side * 36.0;
            let paint = paints[i % paints.len()].clone();
            kit.cube(Vec3::new(x, 1.3, z), Vec3::new(2.44, 2.6, 6.06), &paint);
            // Corrugation ribs facing the hangar.
            for k in 0..9 {
                let rz = z - 2.7 + k as f32 * 0.675;
                kit.cube(
                    Vec3::new(x - side * 1.24, 1.3, rz),
                    Vec3::new(0.05, 2.4, 0.12),
                    &paint,
                );
            }
            if i % 3 == 0 {
                let top = paints[(i + 1) % paints.len()].clone();
                kit.cube(Vec3::new(x, 3.9, z + 0.4), Vec3::new(2.44, 2.6, 6.06), &top);
            }
            i += 1;
        }
    }
    // Jersey barriers along the hangar back edge.
    for k in 0..19 {
        let x = -27.0 + k as f32 * 3.0;
        kit.model(
            "models/facility/concrete_road_barrier_02.glb",
            Vec3::new(x, 0.0, -30.5),
            0.0,
            1.0,
        );
    }
    // Sandbag walls beside the hangar edges.
    let sand = kit.materials.add(StandardMaterial {
        base_color: Color::srgb(0.30, 0.27, 0.20),
        perceptual_roughness: 0.95,
        ..default()
    });
    for side in [-1.0_f32, 1.0] {
        for row in 0..3 {
            for k in 0..12 {
                // Offsets every other row of sandbags for a staggered effect.
                let offset = if row % 2 == 0 { 0.0 } else { 0.3 };
                let z = -26.0 + k as f32 * 0.62 + offset;
                kit.cube(
                    Vec3::new(side * 32.5, 0.14 + row as f32 * 0.26, z),
                    Vec3::new(0.55, 0.26, 0.58),
                    &sand,
                );
            }
        }
    }
}
/// Command tents, floodlight masts with sodium lamps, and parked armored trucks.
fn spawn_tents_and_lights(kit: &mut CampKit) {
    let weave = ridge_normal(kit, true, true, 0.35, 4);
    let canvas = kit.materials.add(StandardMaterial {
        base_color: Color::srgb(0.20, 0.21, 0.17),
        perceptual_roughness: 0.9,
        normal_map_texture: Some(weave),
        uv_transform: Affine2::from_scale(Vec2::splat(40.0)),
        ..default()
    });
    let warm = kit.materials.add(StandardMaterial {
        base_color: Color::BLACK,
        emissive: LinearRgba::rgb(6.0, 3.0, 1.2),
        ..default()
    });
    let steel = kit.surfaces.steel.clone();
    for (x, z) in [(-44.0_f32, -8.0_f32), (-44.0, 8.0), (44.0, -4.0)] {
        // Tent body and a pitched roof made of two tilted slabs.
        kit.cube(Vec3::new(x, 1.1, z), Vec3::new(6.0, 2.2, 9.0), &canvas);
        for side in [-1.0_f32, 1.0] {
            let roof = kit.cube(
                Vec3::new(x + side * 1.55, 2.75, z),
                Vec3::new(3.4, 0.08, 9.4),
                &canvas,
            );
            kit.commands.entity(roof).insert(
                Transform::from_xyz(x + side * 1.55, 2.75, z)
                    .with_rotation(Quat::from_rotation_z(-side * 0.42)),
            );
        }
        // Warm doorway glow facing the hangar.
        let door_x = if x < 0.0 { x + 3.01 } else { x - 3.01 };
        kit.cube(Vec3::new(door_x, 0.9, z), Vec3::new(0.02, 1.8, 1.4), &warm);
        kit.lamp(
            Vec3::new(door_x, 1.6, z),
            Color::srgb(1.0, 0.6, 0.3),
            25_000.0,
            8.0,
        );
    }
    // Floodlight masts: pole, lamp head, volumetric sodium spotlight.
    let sodium = kit.materials.add(StandardMaterial {
        base_color: Color::BLACK,
        emissive: LinearRgba::rgb(40.0, 18.0, 5.0),
        ..default()
    });
    for (x, z) in [
        (-33.0_f32, -28.0_f32),
        (33.0, -28.0),
        (-33.0, 22.0),
        (33.0, 22.0),
        (-50.0, 0.0),
        (50.0, 12.0),
    ] {
        kit.cube(Vec3::new(x, 6.0, z), Vec3::new(0.25, 12.0, 0.25), &steel);
        kit.cube(Vec3::new(x, 12.1, z), Vec3::new(1.8, 0.5, 0.6), &steel);
        kit.cube(Vec3::new(x, 11.82, z), Vec3::new(1.5, 0.04, 0.45), &sodium);
        kit.flood(
            Vec3::new(x, 11.4, z),
            Vec3::new(x * 0.6, 0.0, z + 6.0),
            Color::srgb(1.0, 0.58, 0.25),
        );
    }
    // Parked armored trucks.
    let hull = kit.materials.add(StandardMaterial {
        base_color: Color::srgb(0.13, 0.14, 0.12),
        metallic: 0.7,
        perceptual_roughness: 0.5,
        ..default()
    });
    let tire = kit.materials.add(StandardMaterial {
        base_color: Color::srgb(0.02, 0.02, 0.02),
        perceptual_roughness: 0.8,
        ..default()
    });
    let headlight = kit.materials.add(StandardMaterial {
        base_color: Color::BLACK,
        emissive: LinearRgba::rgb(20.0, 18.0, 14.0),
        ..default()
    });
    for (x, z) in [(-40.0_f32, 24.0_f32), (41.0, 18.0)] {
        kit.cube(Vec3::new(x, 1.2, z), Vec3::new(2.5, 1.4, 7.0), &hull);
        kit.cube(Vec3::new(x, 2.4, z + 2.4), Vec3::new(2.4, 1.2, 2.0), &hull);
        kit.cube(
            Vec3::new(x, 2.6, z - 1.2),
            Vec3::new(2.5, 1.6, 4.2),
            &canvas,
        );
        for wx in [-1.3_f32, 1.3] {
            for wz in [-2.4_f32, 0.0, 2.4] {
                kit.cube(
                    Vec3::new(x + wx, 0.5, z + wz),
                    Vec3::new(0.4, 1.0, 1.0),
                    &tire,
                );
            }
        }
        for hx in [-0.8_f32, 0.8] {
            kit.cube(
                Vec3::new(x + hx, 1.5, z + 3.51),
                Vec3::new(0.3, 0.15, 0.02),
                &headlight,
            );
        }
    }
}
/// Firing range lane lines, distance bars, target rails and a lane number gantry.
fn spawn_range_dressing(kit: &mut CampKit) {
    let glow = kit.glow(1.0);
    let dim = kit.glow(0.25);
    let steel = kit.surfaces.steel.clone();
    // Lane centers between the lane walls at x = -19 and x = -15.
    for x in [-21.0_f32, -17.0, -12.2] {
        // Dashed floor line down each lane.
        for k in 0..8 {
            let z = -9.0 - k as f32 * 1.8;
            kit.cube(Vec3::new(x, 0.006, z), Vec3::new(0.08, 0.012, 0.9), &dim);
        }
        // Distance bars, brightest at the firing line.
        kit.cube(Vec3::new(x, 0.007, -8.4), Vec3::new(3.2, 0.012, 0.1), &glow);
        for z in [-13.0_f32, -18.0] {
            kit.cube(Vec3::new(x, 0.007, z), Vec3::new(3.2, 0.012, 0.1), &dim);
        }
        // Low pop-up target rail at the foot of the backstop.
        kit.cube(Vec3::new(x, 0.12, -23.3), Vec3::new(2.4, 0.24, 0.3), &steel);
    }
    // Overhead lane number gantry with lit lane plates.
    kit.cube(
        Vec3::new(-16.0, 4.2, -8.6),
        Vec3::new(14.0, 0.25, 0.25),
        &steel,
    );
    for x in [-21.0_f32, -17.0, -12.2] {
        kit.cube(Vec3::new(x, 3.8, -8.6), Vec3::new(1.0, 0.6, 0.06), &glow);
    }
    let accent = kit.palette.accent;
    kit.lamp(Vec3::new(-16.0, 3.6, -9.5), accent, 30_000.0, 14.0);
}
/// Wallrun chevrons, ledge glow, hazard edges and a zipline cable between the grapple towers.
fn spawn_parkour_dressing(kit: &mut CampKit) {
    let glow = kit.glow(1.2);
    let hazard = kit.materials.add(StandardMaterial {
        base_color: Color::srgb(0.85, 0.62, 0.08),
        perceptual_roughness: 0.5,
        ..default()
    });
    // Wallrun chevrons on the inner faces of the practice walls.
    for x in [14.57_f32, 18.18] {
        for k in 0..6 {
            let z = -4.5 + k as f32 * 3.0;
            for s in [-1.0_f32, 1.0] {
                let y = 2.6 + s * 0.22;
                let e = kit.cube(Vec3::new(x, y, z), Vec3::new(0.02, 0.08, 0.7), &glow);
                kit.commands.entity(e).insert(
                    Transform::from_xyz(x, y, z).with_rotation(Quat::from_rotation_x(s * 0.6)),
                );
            }
        }
    }
    // Hazard edges on the vault (top 0.82) and mantle (top 1.72) blocks.
    for (z0, z1, top) in [(-1.0_f32, 1.2_f32, 0.82_f32), (3.4, 5.4, 1.72)] {
        for z in [z0, z1] {
            kit.cube(
                Vec3::new(9.0, top + 0.005, z),
                Vec3::new(2.8, 0.01, 0.12),
                &hazard,
            );
        }
    }
    // Zipline cable from the tall grapple tower to the short one.
    let a = Vec3::new(-8.1, 7.3, -0.1);
    let b = Vec3::new(-8.1, 6.1, -12.9);
    let cable = kit.surfaces.steel.clone();
    let mid = (a + b) * 0.5;
    let d = b - a;
    let e = kit.cube(mid, Vec3::new(0.04, d.length(), 0.04), &cable);
    kit.commands.entity(e).insert(
        Transform::from_translation(mid)
            .with_rotation(Quat::from_rotation_arc(Vec3::Y, d.normalize())),
    );
    // Ledge lips glow along the tops of the practice walls.
    for x in [14.275_f32, 18.475] {
        kit.cube(Vec3::new(x, 5.21, 3.0), Vec3::new(0.58, 0.02, 18.0), &glow);
    }
}
/// Propaganda posters, PA speakers, ARGUS terminals, the nanobot spawn pad and the arms dealer stall.
fn spawn_signage(kit: &mut CampKit) {
    let poster = kit.materials.add(StandardMaterial {
        base_color: Color::srgb(0.06, 0.05, 0.05),
        perceptual_roughness: 0.7,
        ..default()
    });
    let emblem = kit.glow(0.8);
    // Clones the steel surface material for use in construction.
    let frame = kit.surfaces.steel.clone();
    // Clones the cyan surface material for use in construction.
    let cyan = kit.surfaces.cyan.clone();
    // Clones the amber surface material for use in construction.
    let amber = kit.surfaces.amber.clone();
    // Clones the gunmetal surface material for use in construction.
    let dark = kit.surfaces.gunmetal.clone();
    // Posters and PA speakers on the inner faces of the hangar ribs.
    for side in [-1.0_f32, 1.0] {
        let x = side * 27.97;
        // Iterates over three z positions to place components vertically.
        for z in [-15.0_f32, -3.0, 9.0] {
            kit.cube(Vec3::new(x, 3.4, z), Vec3::new(0.04, 2.5, 1.7), &frame);
            kit.cube(
                Vec3::new(x - side * 0.03, 3.4, z),
                Vec3::new(0.02, 2.3, 1.5),
                &poster,
            );
            kit.cube(
                Vec3::new(x - side * 0.045, 4.2, z),
                Vec3::new(0.01, 0.12, 1.5),
                &amber,
            );
            kit.cube(
                Vec3::new(x - side * 0.045, 2.8, z),
                Vec3::new(0.01, 0.5, 0.5),
                &emblem,
            );
            // PA speaker: box with a horn.
            kit.cube(
                Vec3::new(x - side * 0.2, 7.2, z),
                Vec3::new(0.4, 0.5, 0.5),
                &dark,
            );
            kit.cube(
                Vec3::new(x - side * 0.5, 7.2, z),
                Vec3::new(0.25, 0.35, 0.35),
                &frame,
            );
        }
        // ARGUS terminal beside the rib at z = 9.
        let tx = side * 27.3;
        // A 2 mm skin covers the map solid without coplanar faces.
        kit.cube(
            Vec3::new(tx, 0.75, 10.8),
            Vec3::new(0.604, 1.504, 0.504),
            &dark,
        );
        kit.cube(
            Vec3::new(tx - side * 0.31, 1.15, 10.8),
            Vec3::new(0.02, 0.45, 0.38),
            &cyan,
        );
        kit.lamp(
            Vec3::new(tx - side * 0.8, 1.2, 10.8),
            Color::srgb(0.3, 0.85, 1.0),
            4_000.0,
            4.0,
        );
    }
    // Additive banner stays at z = 13, well ahead of the spawn camera at z = 6.
    let g = kit.palette.glow;
    let holo = kit.materials.add(StandardMaterial {
        base_color: Color::srgba(0.0, 0.0, 0.0, 1.0),
        emissive: LinearRgba::rgb(g.red * 0.9, g.green * 0.9, g.blue * 0.9),
        alpha_mode: AlphaMode::Add,
        ..default()
    });
    // Iterates six times to create segments of the banner.
    for k in 0..6 {
        kit.cube(
            Vec3::new(0.0, 3.2 + k as f32 * 0.22, 13.0),
            Vec3::new(6.0, 0.08, 0.01),
            &holo,
        );
    }
    // Nanobot assembly spawn pad around the hub spawn point.
    let ring = kit.glow(4.0);
    // Creates an annulus mesh for the outer ring of the pad.
    let ring_mesh = kit.meshes.add(Annulus::new(1.25, 1.6));
    // Creates an annulus mesh for the inner ring of the pad.
    let inner_mesh = kit.meshes.add(Annulus::new(0.55, 0.65));
    let core_mesh = kit.meshes.add(Circle::new(1.2));
    let flat = Quat::from_rotation_x(-std::f32::consts::FRAC_PI_2);
    kit.commands.spawn((
        Mesh3d(ring_mesh),
        MeshMaterial3d(ring.clone()),
        Transform::from_xyz(0.0, 0.012, 6.0).with_rotation(flat),
    ));
    kit.commands.spawn((
        Mesh3d(inner_mesh),
        MeshMaterial3d(ring.clone()),
        Transform::from_xyz(0.0, 0.012, 6.0).with_rotation(flat),
    ));
    kit.commands.spawn((
        Mesh3d(core_mesh),
        MeshMaterial3d(dark.clone()),
        Transform::from_xyz(0.0, 0.008, 6.0).with_rotation(flat),
    ));
    let pad_mesh = kit.meshes.add(Cylinder::new(1.6, 0.01));
    let core_mesh = kit.meshes.add(Cylinder::new(1.4, 0.012));
    let dot_mesh = kit.meshes.add(Cylinder::new(0.35, 0.014));
    kit.commands.spawn((
        Mesh3d(pad_mesh),
        MeshMaterial3d(ring.clone()),
        Transform::from_xyz(0.0, 0.005, 6.0),
    ));
    kit.commands.spawn((
        Mesh3d(core_mesh),
        MeshMaterial3d(dark.clone()),
        Transform::from_xyz(0.0, 0.006, 6.0),
    ));
    kit.commands.spawn((
        Mesh3d(dot_mesh),
        MeshMaterial3d(ring),
        Transform::from_xyz(0.0, 0.007, 6.0),
    ));
    let accent = kit.palette.accent;
    kit.lamp(Vec3::new(0.0, 2.5, 6.0), accent, 12_000.0, 6.0);
    // Low nanobot motes mark the forward rim in the spawn view without a light volume.
    // Entire meshes stay below 1.2 m and outside the camera's 0.8 m horizontal radius.
    let mote = kit.glow(2.0);
    let mote_mesh = kit.meshes.add(Cuboid::new(0.045, 0.07, 0.045));
    for (x, y, z) in [
        (-0.85, 0.85, 7.1),
        (-0.55, 1.05, 7.3),
        (-0.25, 0.95, 7.45),
        (0.25, 1.05, 7.45),
        (0.55, 0.85, 7.3),
        (0.85, 0.95, 7.1),
    ] {
        kit.commands.spawn((
            Mesh3d(mote_mesh.clone()),
            MeshMaterial3d(mote.clone()),
            Transform::from_xyz(x, y, z),
        ));
    }
    // Arms dealer stall: neutral trader counter, back wall, canopy and a work lamp.
    kit.cube(
        Vec3::new(-26.6, 0.5, 18.0),
        Vec3::new(0.904, 1.004, 2.604),
        &frame,
    );
    kit.cube(
        Vec3::new(-26.6, 1.02, 18.0),
        Vec3::new(1.0, 0.04, 2.7),
        &dark,
    );
    kit.cube(Vec3::new(-27.4, 1.6, 18.0), Vec3::new(0.1, 3.2, 2.6), &dark);
    let canopy = kit.cube(
        Vec3::new(-26.4, 2.9, 18.0),
        Vec3::new(1.8, 0.05, 3.0),
        &frame,
    );
    kit.commands
        .entity(canopy)
        .insert(Transform::from_xyz(-26.4, 2.9, 18.0).with_rotation(Quat::from_rotation_z(-0.18)));
    kit.cube(
        Vec3::new(-26.6, 1.12, 17.4),
        Vec3::new(0.5, 0.18, 0.3),
        &amber,
    );
    // Sodium work light under Sato's canopy also reaches the stock and apron.
    kit.cube(
        Vec3::new(-26.2, 2.65, 18.0),
        Vec3::new(0.22, 0.08, 1.2),
        &amber,
    );
    kit.lamp(
        Vec3::new(-26.2, 2.5, 18.0),
        Color::srgb(1.0, 0.76, 0.48),
        30_000.0,
        9.0,
    );
}
/// Blackwater Ridge: the old NFR base wall and blast gate looming past the gauntlet.
fn spawn_base_wall(kit: &mut CampKit) {
    let z = BASE_WALL_Z;
    let concrete = kit.materials.add(StandardMaterial {
        base_color: Color::srgb(0.16, 0.16, 0.17),
        perceptual_roughness: 0.85,
        ..default()
    });
    let steel = kit.surfaces.steel.clone();
    let band = kit.surfaces.amber.clone();
    let red = kit.materials.add(StandardMaterial {
        base_color: Color::BLACK,
        emissive: LinearRgba::rgb(48.0, 1.2, 0.6),
        ..default()
    });
    let seam = kit.materials.add(StandardMaterial {
        base_color: Color::BLACK,
        emissive: LinearRgba::rgb(120.0, 2.4, 1.2),
        ..default()
    });
    // One small feathered texture and one quad mesh serve the horizon and shafts.
    // These additive emitters retain depth testing and never cast shadows.
    let mut pixels = Vec::with_capacity(64 * 64 * 4);
    for y in 0..64 {
        for x in 0..64 {
            let u = x as f32 / 63.0 * 2.0 - 1.0;
            let v = y as f32 / 63.0 * 2.0 - 1.0;
            let glow = ((1.0 - u * u) * (1.0 - v * v)).powi(3);
            let value = (glow * 255.0) as u8;
            pixels.extend([value, value, value, 255]);
        }
    }
    let mut image = Image::new(
        Extent3d {
            width: 64,
            height: 64,
            depth_or_array_layers: 1,
        },
        TextureDimension::D2,
        pixels,
        TextureFormat::Rgba8Unorm,
        RenderAssetUsages::RENDER_WORLD,
    );
    image.sampler = ImageSampler::linear();
    let glow_texture = kit.images.add(image);
    let glow_mesh = kit.meshes.add(Rectangle::new(1.0, 1.0));
    let horizon = kit.materials.add(StandardMaterial {
        base_color: Color::BLACK,
        emissive: LinearRgba::rgb(1.8, 0.7, 0.3),
        emissive_texture: Some(glow_texture.clone()),
        alpha_mode: AlphaMode::Add,
        cull_mode: None,
        reflectance: 0.0,
        // Distant sky glow is behind the wall, outside the local haze.
        fog_enabled: false,
        ..default()
    });
    kit.commands.spawn((
        Mesh3d(glow_mesh.clone()),
        MeshMaterial3d(horizon),
        Transform::from_xyz(0.0, 65.0, z + 120.0).with_scale(Vec3::new(760.0, 240.0, 1.0)),
        NotShadowCaster,
    ));
    let shaft = kit.materials.add(StandardMaterial {
        base_color: Color::BLACK,
        emissive: LinearRgba::rgb(6.0, 0.15, 0.075),
        emissive_texture: Some(glow_texture),
        alpha_mode: AlphaMode::Add,
        cull_mode: None,
        reflectance: 0.0,
        // Fog tint on the black feathered edges would reveal the whole quad.
        fog_enabled: false,
        ..default()
    });
    for side in [-1.0_f32, 1.0] {
        // Wall segment beside the 30 m gate opening.
        kit.cube(
            Vec3::new(side * 105.0, 30.0, z),
            Vec3::new(180.0, 60.0, 8.0),
            &concrete,
        );
        // Buttresses with red marker lights.
        for k in 0..9 {
            let x = side * (24.0 + k as f32 * 20.0);
            kit.cube(
                Vec3::new(x, 26.0, z - 6.0),
                Vec3::new(6.0, 52.0, 6.0),
                &concrete,
            );
            kit.cube(Vec3::new(x, 50.0, z - 9.05), Vec3::new(1.2, 0.6, 0.1), &red);
        }
        // Gate towers.
        kit.cube(
            Vec3::new(side * 19.0, 38.0, z - 4.0),
            Vec3::new(8.0, 76.0, 14.0),
            &concrete,
        );
        kit.cube(
            Vec3::new(side * 19.0, 74.0, z - 11.1),
            Vec3::new(5.0, 1.0, 0.2),
            &red,
        );
        kit.lamp(
            Vec3::new(side * 19.0, 72.0, z - 14.0),
            Color::srgb(1.0, 0.1, 0.05),
            2_000_000.0,
            60.0,
        );
    }
    // Blast door halves, slightly ajar.
    kit.cube(
        Vec3::new(-7.4, 22.0, z + 1.0),
        Vec3::new(15.0, 44.0, 3.0),
        &steel,
    );
    kit.cube(
        Vec3::new(7.6, 22.0, z + 1.0),
        Vec3::new(15.0, 44.0, 3.0),
        &steel,
    );
    for y in [6.0_f32, 18.0, 30.0] {
        kit.cube(Vec3::new(0.0, y, z - 0.6), Vec3::new(30.0, 0.5, 0.1), &band);
    }
    // Red light spilling through the gate seam.
    kit.cube(
        Vec3::new(0.1, 22.0, z - 0.6),
        Vec3::new(0.55, 44.0, 0.1),
        &seam,
    );
    // Tall markers and upward shafts read above the lane walls from the hub.
    // Ten cheap mesh beams avoid adding distant shadow maps or volumetric lights.
    for (x, top) in [
        (-164.0, 60.0),
        (-124.0, 60.0),
        (-84.0, 60.0),
        (-44.0, 60.0),
        (-19.0, 76.0),
        (19.0, 76.0),
        (44.0, 60.0),
        (84.0, 60.0),
        (124.0, 60.0),
        (164.0, 60.0),
    ] {
        kit.cube(
            Vec3::new(x, top + 3.0, z - 4.0),
            Vec3::new(0.6, 6.0, 0.6),
            &steel,
        );
        let marker = kit.cube(
            Vec3::new(x, top + 5.0, z - 4.0),
            Vec3::new(0.9, 2.0, 0.9),
            &red,
        );
        kit.commands.entity(marker).insert(NotShadowCaster);
        kit.commands.spawn((
            Mesh3d(glow_mesh.clone()),
            MeshMaterial3d(shaft.clone()),
            Transform::from_xyz(x, top + 20.0, z - 4.0).with_scale(Vec3::new(3.0, 32.0, 1.0)),
            NotShadowCaster,
        ));
    }
}
/// Surveillance drone circling the camp.
#[derive(Component)]
pub struct Drone {
    pub center: Vec3,
    pub radius: f32,
    pub speed: f32,
    pub phase: f32,
}

/// Function to spawn surveillance drones around the camp.
fn spawn_drones(kit: &mut CampKit) {
    // Clones the gunmetal surface material for drone bodies.
    let body = kit.surfaces.gunmetal.clone();
    // Creates a glowing light material for drone lights.
    let light = kit.glow(2.0);
    let paths = [
        (0.0_f32, 0.0_f32, 34.0_f32, 22.0_f32),
        (-40.0, 10.0, 14.0, 16.0),
        (30.0, 60.0, 20.0, 26.0),
    ];
    for (i, (cx, cz, radius, height)) in paths.into_iter().enumerate() {
        // Spawns the main body of the drone as a cuboid.
        let hull = kit
            .commands
            .spawn((
                Mesh3d(kit.meshes.add(Cuboid::new(0.9, 0.25, 0.6))),
                MeshMaterial3d(body.clone()),
                Transform::IDENTITY,
            ))
            .id();
        let arms = kit
            .commands
            .spawn((
                Mesh3d(kit.meshes.add(Cuboid::new(1.6, 0.06, 0.06))),
                MeshMaterial3d(body.clone()),
                Transform::IDENTITY,
            ))
            .id();
        // Spawns the light on the drone as a small cuboid.
        let lamp = kit
            .commands
            .spawn((
                Mesh3d(kit.meshes.add(Cuboid::new(0.12, 0.06, 0.12))),
                MeshMaterial3d(light.clone()),
                Transform::from_xyz(0.0, -0.15, 0.0),
            ))
            .id();
        kit.commands
            .spawn((
                Transform::from_xyz(cx + radius, height, cz),
                Visibility::default(),
                Drone {
                    center: Vec3::new(cx, height, cz),
                    radius,
                    speed: 0.12 + i as f32 * 0.05,
                    phase: i as f32 * 2.1,
                },
            ))
            .add_children(&[hull, arms, lamp]);
    }
}

/// Moves drones around their circles.
pub fn animate_drones(time: Res<Time>, mut drones: Query<(&Drone, &mut Transform)>) {
    for (drone, mut transform) in &mut drones {
        // Calculates the angle of rotation based on time and speed.
        let a = drone.phase + time.elapsed_secs() * drone.speed;
        transform.translation = drone.center
            + Vec3::new(
                a.cos() * drone.radius,
                (a * 3.0).sin() * 0.4,
                a.sin() * drone.radius,
            );
        transform.rotation = Quat::from_rotation_y(-a);
    }
}
/// One falling rain streak. Wraps back to the top when it reaches the ground.
#[derive(Component)]
pub struct RainStreak {
    pub speed: f32,
}

/// Constant for the top boundary of the rain area.
const RAIN_TOP: f32 = 28.0;

/// Function to spawn rain streaks across the camp.
fn spawn_rain(kit: &mut CampKit) {
    let mesh = kit.meshes.add(Cuboid::new(0.012, 0.55, 0.012));
    let mat = kit.materials.add(StandardMaterial {
        base_color: Color::srgba(0.7, 0.75, 0.85, 0.22),
        emissive: LinearRgba::rgb(0.25, 0.27, 0.32),
        alpha_mode: AlphaMode::Blend,
        unlit: true,
        ..default()
    });
    // Seeds a pseudo-random number generator for consistent randomness.
    let mut seed: u32 = 0x9E37_79B9;
    // Defines a closure to generate pseudo-random numbers.
    let mut next = move || {
        seed ^= seed << 13;
        seed ^= seed >> 17;
        seed ^= seed << 5;
        seed as f32 / u32::MAX as f32
    };
    let mut placed = 0;
    while placed < 1800 {
        let x = -70.0 + next() * 140.0;
        let z = -60.0 + next() * 140.0;
        // Keep rain out of the covered hangar.
        if x.abs() < 29.0 && z < 24.0 && z > -29.0 {
            continue;
        }
        // Randomly places the rain streak within the defined top boundary.
        let y = next() * RAIN_TOP;
        kit.commands.spawn((
            Mesh3d(mesh.clone()),
            MeshMaterial3d(mat.clone()),
            Transform::from_xyz(x, y, z),
            RainStreak {
                speed: 16.0 + next() * 6.0,
            },
        ));
        placed += 1;
    }
}

/// Drops rain streaks and wraps them back to the top.
pub fn animate_rain(time: Res<Time>, mut streaks: Query<(&RainStreak, &mut Transform)>) {
    let dt = time.delta_secs();
    for (streak, mut transform) in &mut streaks {
        transform.translation.y -= streak.speed * dt;
        if transform.translation.y < 0.0 {
            transform.translation.y += RAIN_TOP;
        }
    }
}

/// One large fog volume over the camp so the volumetric lights show visible beams.
fn spawn_camp_fog(kit: &mut CampKit) {
    kit.commands.spawn((
        FogVolume {
            fog_color: Color::srgb(0.55, 0.6, 0.7),
            // Light haze for the beams, layered over the existing valley height fog.
            density_factor: 0.02,
            ..default()
        },
        Transform::from_xyz(0.0, 10.0, 60.0).with_scale(Vec3::new(260.0, 22.0, 420.0)),
    ));
}

/// Supply clusters beside the containers, tent doors and arms dealer.
fn spawn_model_props(kit: &mut CampKit) {
    /// Path to the old military crate model.
    const CRATE: &str = "models/props/old_military_crate.glb";
    /// Path to the barrel model.
    const BARREL: &str = "models/props/barrel_02.glb";
    /// Path to the ammo box model.
    const AMMO: &str = "models/props/ammo_box.glb";
    /// Path to the utility box model.
    const UTILITY: &str = "models/props/utility_box_01.glb";
    /// Path to the steel frame shelves model.
    const SHELVES: &str = "models/props/steel_frame_shelves_01.glb";
    /// Path to the wet floor sign model.
    const SIGN: &str = "models/props/wet_floor_sign_01.glb";
    /// Path to the industrial pipes model.
    const PIPES: &str = "models/facility/modular_industrial_pipes_01.glb";

    // Keep these clusters outside the hangar slab and clear of the sandbags.
    for (i, z) in [-12.0_f32, -7.0, -1.0, 6.0, 12.0].into_iter().enumerate() {
        let yaw = i as f32 * 0.7;
        kit.model(CRATE, Vec3::new(-32.4, 0.0, z), yaw, 1.0);
        kit.model(CRATE, Vec3::new(32.4, 0.0, z + 1.5), -yaw, 1.0);
        kit.model(AMMO, Vec3::new(-31.2, 0.0, z + 1.8), yaw * 0.5, 1.0);
        kit.model(AMMO, Vec3::new(31.2, 0.0, z - 1.0), -yaw * 0.5, 1.0);
    }
    for (x, z) in [
        (-31.6_f32, 8.5_f32),
        (-31.0, 9.3),
        (-32.0, 9.6),
        (31.5, -3.5),
        (31.0, -2.7),
        (32.0, -2.4),
    ] {
        kit.model(BARREL, Vec3::new(x, 0.0, z), x + z, 1.0);
    }
    // Supplies flank the tent entrances, leaving the glowing doorways clear.
    for (x, z) in [(-39.4_f32, -10.5_f32), (-39.4, 10.5), (39.4, -6.5)] {
        kit.model(CRATE, Vec3::new(x, 0.0, z), 0.15, 1.0);
        kit.model(BARREL, Vec3::new(x, 0.0, z + 1.4), -0.3, 1.0);
    }
    kit.model(
        UTILITY,
        Vec3::new(30.6, 0.0, 14.5),
        std::f32::consts::PI,
        1.0,
    );
    kit.model(UTILITY, Vec3::new(-30.6, 0.0, -20.5), 0.0, 1.0);

    // Stock at the end of the stall and on its counter, clear of the floor lanes.
    kit.model(
        SHELVES,
        Vec3::new(-26.6, 0.005, 20.5),
        std::f32::consts::FRAC_PI_2,
        1.0,
    );
    kit.model(CRATE, Vec3::new(-26.5, 0.005, 21.8), 0.1, 1.0);
    kit.model(AMMO, Vec3::new(-26.6, 1.04, 18.4), 0.0, 1.0);
    kit.model(SIGN, Vec3::new(-25.0, 0.005, 15.5), 0.6, 1.0);
    kit.model(SIGN, Vec3::new(30.6, 0.0, 16.0), -0.4, 1.0);

    // Spare pipe sections mounted on the east container wall. The authored pivot
    // is about one meter above the lowest section, so lift it clear of the apron.
    kit.model(
        PIPES,
        Vec3::new(37.4, 1.01, -14.0),
        std::f32::consts::FRAC_PI_2,
        1.0,
    );
}

/// Tiling RGBA normal map with sine ridges. along_x makes ridges vary along x.
/// Use a nonzero period that divides 64 so the texture repeats seamlessly.
fn ridge_normal(
    kit: &mut CampKit,
    along_x: bool,
    cross: bool,
    strength: f32,
    period_px: usize,
) -> Handle<Image> {
    let size = 64usize;
    let mut data = Vec::with_capacity(size * size * 4);
    for y in 0..size {
        for x in 0..size {
            let tx = (x % period_px) as f32 / period_px as f32 * std::f32::consts::TAU;
            let ty = (y % period_px) as f32 / period_px as f32 * std::f32::consts::TAU;
            let mut nx = 0.0;
            let mut ny = 0.0;
            if along_x || cross {
                nx = -tx.cos() * strength;
            }
            if !along_x || cross {
                ny = -ty.cos() * strength;
            }
            let n = Vec3::new(nx, ny, 1.0).normalize();
            data.push(((n.x * 0.5 + 0.5) * 255.0) as u8);
            data.push(((n.y * 0.5 + 0.5) * 255.0) as u8);
            data.push(((n.z * 0.5 + 0.5) * 255.0) as u8);
            data.push(255);
        }
    }
    let mut image = Image::new(
        Extent3d {
            width: size as u32,
            height: size as u32,
            depth_or_array_layers: 1,
        },
        TextureDimension::D2,
        data,
        TextureFormat::Rgba8Unorm,
        RenderAssetUsages::RENDER_WORLD,
    );
    image.sampler = ImageSampler::Descriptor(ImageSamplerDescriptor {
        address_mode_u: ImageAddressMode::Repeat,
        address_mode_v: ImageAddressMode::Repeat,
        ..ImageSamplerDescriptor::linear()
    });
    kit.images.add(image)
}

#[cfg(test)]
mod tests {

    use super::*;
    #[test]
    fn bastion_is_a_palette_swap() {
        let k = CampPalette::for_corp(Corp::Kestrel);
        let b = CampPalette::for_corp(Corp::Bastion);
        assert!(k.glow.red > k.glow.blue);
        assert!(b.glow.blue > b.glow.red);
    }
}
