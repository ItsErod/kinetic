//! Training facility meshes. Collision lives in the sim; this is the PBR set.

use bevy::asset::RenderAssetUsages;
use bevy::camera::visibility::RenderLayers;
use bevy::light::{CascadeShadowConfigBuilder, NotShadowCaster};
use bevy::mesh::{Indices, Mesh};
use bevy::prelude::*;
use bevy::render::render_resource::PrimitiveTopology;
use kinetic_protocol::{PropKind, SlopeDef, SurfaceMaterial, TargetKind, Vec3 as PVec};

use crate::Game;

pub const VIEW_LAYER: usize = 1;

pub fn spawn(
    mut commands: Commands,
    game: Res<Game>,
    mut meshes: ResMut<Assets<Mesh>>,
    mut materials: ResMut<Assets<StandardMaterial>>,
) {
    let concrete = mat(
        &mut materials,
        Color::srgb(0.55, 0.56, 0.58),
        0.04,
        0.88,
        None,
    );
    let steel = mat(
        &mut materials,
        Color::srgb(0.34, 0.37, 0.4),
        0.82,
        0.32,
        None,
    );
    let rubber = mat(
        &mut materials,
        Color::srgb(0.12, 0.13, 0.14),
        0.05,
        0.95,
        None,
    );
    let hazard = mat(
        &mut materials,
        Color::srgb(0.85, 0.55, 0.12),
        0.15,
        0.45,
        Some(LinearRgba::rgb(1.2, 0.45, 0.05)),
    );
    let cyan = mat(
        &mut materials,
        Color::srgb(0.15, 0.85, 0.95),
        0.2,
        0.35,
        Some(LinearRgba::rgb(0.0, 6.0, 8.0)),
    );
    let amber = mat(
        &mut materials,
        Color::srgb(1.0, 0.62, 0.18),
        0.25,
        0.4,
        Some(LinearRgba::rgb(6.0, 2.2, 0.2)),
    );
    let holo = mat(
        &mut materials,
        Color::srgba(0.35, 0.9, 1.0, 0.55),
        0.05,
        0.2,
        Some(LinearRgba::rgb(0.0, 8.0, 12.0)),
    );

    for solid in &game.map.solids {
        let (mesh, transform) = cuboid(solid.min, solid.max);
        let material = match solid.material {
            SurfaceMaterial::Concrete => concrete.clone(),
            SurfaceMaterial::Steel => steel.clone(),
            SurfaceMaterial::Rubber => rubber.clone(),
            SurfaceMaterial::Hazard => hazard.clone(),
            SurfaceMaterial::CyanAccent => cyan.clone(),
            SurfaceMaterial::AmberAccent => amber.clone(),
            SurfaceMaterial::Holo => holo.clone(),
        };
        commands.spawn((
            Mesh3d(meshes.add(mesh)),
            MeshMaterial3d(material),
            transform,
        ));
    }

    let slope_mat = materials.add(StandardMaterial {
        base_color: Color::srgb(0.42, 0.44, 0.46),
        metallic: 0.08,
        perceptual_roughness: 0.72,
        cull_mode: None,
        ..default()
    });
    for slope in &game.map.slopes {
        commands.spawn((
            Mesh3d(meshes.add(slope_mesh(slope))),
            MeshMaterial3d(slope_mat.clone()),
        ));
    }

    for (index, target) in game.map.targets.iter().enumerate() {
        let body_center = mid(target.body_min, target.body_max);
        let body_size = size(target.body_min, target.body_max);
        let head_center = mid(target.head_min, target.head_max);
        let head_size = size(target.head_min, target.head_max);
        let material = if target.kind == TargetKind::Popup {
            amber.clone()
        } else {
            cyan.clone()
        };
        let root = commands
            .spawn((
                CourseTarget {
                    index,
                    rest: glam_v(body_center),
                    dead: false,
                },
                Transform::from_translation(glam_v(body_center)),
                Visibility::default(),
            ))
            .id();
        let body = commands
            .spawn((
                Mesh3d(meshes.add(Cuboid::new(body_size.x, body_size.y, body_size.z))),
                MeshMaterial3d(material.clone()),
                Transform::IDENTITY,
                NotShadowCaster,
            ))
            .id();
        let head_local = glam_v(head_center) - glam_v(body_center);
        let head = commands
            .spawn((
                Mesh3d(meshes.add(Cuboid::new(head_size.x, head_size.y, head_size.z))),
                MeshMaterial3d(material),
                Transform::from_translation(head_local),
                NotShadowCaster,
            ))
            .id();
        commands.entity(root).add_child(body);
        commands.entity(root).add_child(head);
    }

    for prop in &game.map.props {
        let material = match prop.kind {
            PropKind::Bench | PropKind::Locker => steel.clone(),
            PropKind::HoloWall | PropKind::GatePillar | PropKind::LightStrip => cyan.clone(),
            PropKind::Marker | PropKind::Pillar => amber.clone(),
        };
        commands.spawn((
            Mesh3d(meshes.add(Cuboid::new(
                prop.size.x.max(0.02),
                prop.size.y.max(0.02),
                prop.size.z.max(0.02),
            ))),
            MeshMaterial3d(material),
            Transform::from_translation(glam_v(prop.position)),
            NotShadowCaster,
        ));
        if !prop.label.is_empty() {
            commands.spawn((
                Text2d::new(prop.label.clone()),
                TextFont::from_font_size(FontSize::Px(72.0)),
                TextColor(Color::srgb(0.75, 0.95, 1.0)),
                Transform::from_translation(
                    glam_v(prop.position) + Vec3::Y * (prop.size.y * 0.5 + 0.35),
                )
                .with_scale(Vec3::splat(0.012)),
            ));
        }
    }

    commands.spawn((
        DirectionalLight {
            illuminance: 22_000.0,
            shadow_maps_enabled: true,
            color: Color::srgb(1.0, 0.97, 0.92),
            ..default()
        },
        Transform::from_xyz(-30.0, 48.0, 12.0).looking_at(Vec3::new(0.0, 0.0, 40.0), Vec3::Y),
        CascadeShadowConfigBuilder {
            first_cascade_far_bound: 18.0,
            maximum_distance: 120.0,
            ..default()
        }
        .build(),
        RenderLayers::from_layers(&[0, VIEW_LAYER]),
    ));

    commands.spawn((
        PointLight {
            color: Color::srgb(0.45, 0.9, 1.0),
            intensity: 18_000.0,
            range: 16.0,
            shadow_maps_enabled: false,
            ..default()
        },
        Transform::from_xyz(-2.0, 3.2, 8.0),
        RenderLayers::from_layers(&[0, VIEW_LAYER]),
    ));
    commands.spawn((
        PointLight {
            color: Color::srgb(1.0, 0.65, 0.25),
            intensity: 12_000.0,
            range: 12.0,
            shadow_maps_enabled: false,
            ..default()
        },
        Transform::from_xyz(6.0, 2.4, 8.5),
        RenderLayers::from_layers(&[0, VIEW_LAYER]),
    ));
}

fn mat(
    materials: &mut Assets<StandardMaterial>,
    color: Color,
    metallic: f32,
    roughness: f32,
    emissive: Option<LinearRgba>,
) -> Handle<StandardMaterial> {
    materials.add(StandardMaterial {
        base_color: color,
        metallic,
        perceptual_roughness: roughness,
        emissive: emissive.unwrap_or(LinearRgba::BLACK),
        ..default()
    })
}

fn cuboid(min: PVec, max: PVec) -> (Cuboid, Transform) {
    let size = size(min, max);
    let center = mid(min, max);
    (
        Cuboid::new(size.x.max(0.02), size.y.max(0.02), size.z.max(0.02)),
        Transform::from_translation(glam_v(center)),
    )
}

fn mid(a: PVec, b: PVec) -> PVec {
    PVec::new((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, (a.z + b.z) * 0.5)
}

fn size(a: PVec, b: PVec) -> PVec {
    PVec::new((b.x - a.x).abs(), (b.y - a.y).abs(), (b.z - a.z).abs())
}

pub fn glam_v(v: PVec) -> Vec3 {
    Vec3::new(v.x, v.y, v.z)
}

fn slope_mesh(slope: &SlopeDef) -> Mesh {
    let y0 = slope.y_at_z_min;
    let y1 = slope.y_at_z_max;
    let base = y0.min(y1) - 0.5;
    let x0 = slope.x_min;
    let x1 = slope.x_max;
    let z0 = slope.z_min;
    let z1 = slope.z_max;
    let top = [
        Vec3::new(x0, y0, z0),
        Vec3::new(x1, y0, z0),
        Vec3::new(x1, y1, z1),
        Vec3::new(x0, y1, z1),
    ];
    let bot = [
        Vec3::new(x0, base, z0),
        Vec3::new(x1, base, z0),
        Vec3::new(x1, base, z1),
        Vec3::new(x0, base, z1),
    ];
    let mut positions = Vec::new();
    let mut normals = Vec::new();
    let mut uvs = Vec::new();
    let mut indices = Vec::new();
    let faces = [
        (
            [top[0], top[1], top[2], top[3]],
            (top[1] - top[0]).cross(top[3] - top[0]).normalize_or_zero(),
        ),
        ([bot[0], bot[3], bot[2], bot[1]], Vec3::NEG_Y),
        ([top[0], bot[0], bot[1], top[1]], Vec3::NEG_Z),
        ([top[3], top[2], bot[2], bot[3]], Vec3::Z),
        ([top[0], top[3], bot[3], bot[0]], Vec3::NEG_X),
        ([top[1], bot[1], bot[2], top[2]], Vec3::X),
    ];
    for (corners, normal) in faces {
        let base_index = positions.len() as u32;
        for (i, corner) in corners.iter().enumerate() {
            positions.push(corner.to_array());
            normals.push(normal.to_array());
            uvs.push([((i % 2) as f32), ((i / 2) as f32)]);
        }
        indices.extend([
            base_index,
            base_index + 1,
            base_index + 2,
            base_index,
            base_index + 2,
            base_index + 3,
        ]);
    }
    Mesh::new(
        PrimitiveTopology::TriangleList,
        RenderAssetUsages::MAIN_WORLD | RenderAssetUsages::RENDER_WORLD,
    )
    .with_inserted_attribute(Mesh::ATTRIBUTE_POSITION, positions)
    .with_inserted_attribute(Mesh::ATTRIBUTE_NORMAL, normals)
    .with_inserted_attribute(Mesh::ATTRIBUTE_UV_0, uvs)
    .with_inserted_indices(Indices::U32(indices))
}

#[derive(Component)]
pub struct CourseTarget {
    pub index: usize,
    pub rest: Vec3,
    pub dead: bool,
}
