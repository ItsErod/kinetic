//! Training facility meshes. Collision lives in the sim; this is the PBR set.

use bevy::asset::RenderAssetUsages;
use bevy::camera::visibility::RenderLayers;
use bevy::light::{
    CascadeShadowConfigBuilder, DirectionalLightShadowMap, NotShadowCaster, VolumetricLight,
};
use bevy::mesh::{Indices, Mesh};
use bevy::prelude::*;
use bevy::render::render_resource::PrimitiveTopology;
use kinetic_protocol::{PropKind, SlopeDef, SurfaceMaterial, Vec3 as PVec};

use crate::surface::{tiled_box, Surfaces};
use crate::Game;

pub const VIEW_LAYER: usize = 1;

/// Spawns the solid objects from the game map into the scene.
pub fn spawn(
    mut commands: Commands,
    game: Res<Game>,
    mut meshes: ResMut<Assets<Mesh>>,
    surfaces: Res<Surfaces>,
    mut images: ResMut<Assets<Image>>,
) {
    // Stores the concrete material for later use.
    let concrete = surfaces.concrete.clone();
    // Stores the steel material for later use.
    let steel = surfaces.steel.clone();
    // Stores the rubber material for later use.
    let rubber = surfaces.grip.clone();
    let hazard = surfaces.amber.clone();
    // Stores the hazard material for later use.
    let cyan = surfaces.cyan.clone();
    // Stores the cyan accent material for later use.
    let amber = surfaces.amber.clone();
    // Stores the amber accent material for later use.
    let holo = surfaces.blue.clone();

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

    let slope_mat = surfaces.concrete.clone();
    for slope in &game.map.slopes {
        commands.spawn((
            Mesh3d(meshes.add(slope_mesh(slope))),
            MeshMaterial3d(slope_mat.clone()),
        ));
    }

    let mut target_cache = crate::surface::MeshCache::default();
    for (index, target) in game.map.targets.iter().enumerate() {
        // Calculates the center of the target body.
        let center = glam_v(mid(target.body_min, target.body_max));
        let root = commands
            .spawn((
                CourseTarget {
                    index,
                    rest: center,
                    dead: false,
                },
                Transform::from_translation(center),
                Visibility::default(),
            ))
            .id();
        crate::facility::target(
            &mut commands,
            &mut meshes,
            &mut target_cache,
            &surfaces,
            root,
            target,
        );
    }

    // Skips spawning marker props to replace old floating markers.
    for prop in &game.map.props {
        // Mesh wayfinding replaces the old floating marker bars.
        if prop.kind == PropKind::Marker {
            continue;
        }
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
            Transform::from_translation(glam_v(prop.position))
                .with_rotation(Quat::from_rotation_y(prop.yaw)),
            NotShadowCaster,
        ));
    }

    commands.spawn((
        DirectionalLight {
            illuminance: 1050.0,
            shadow_depth_bias: 0.04,
            shadow_normal_bias: 0.5,
            shadow_maps_enabled: true,
            color: Color::srgb(1.0, 0.66, 0.45),
            ..default()
        },
        VolumetricLight,
        Transform::from_xyz(-30.0, 70.0, 12.0).looking_at(Vec3::new(0.0, 0.0, 40.0), Vec3::Y),
        CascadeShadowConfigBuilder {
            num_cascades: 4,
            first_cascade_far_bound: 6.0,
            maximum_distance: 220.0,
            ..default()
        }
        .build(),
        RenderLayers::from_layers(&[0, VIEW_LAYER]),
    ));

    commands.insert_resource(DirectionalLightShadowMap { size: 4096 });
    crate::atmosphere::height_fog(&mut commands, &mut images);
}

/// Creates a cuboid mesh and transform based on given minimum and maximum points.
fn cuboid(min: PVec, max: PVec) -> (Mesh, Transform) {
    let size = glam_v(size(min, max)).max(Vec3::splat(0.02));
    (
        tiled_box(size),
        Transform::from_translation(glam_v(mid(min, max))),
    )
}

/// Calculates the midpoint between two points.
fn mid(a: PVec, b: PVec) -> PVec {
    PVec::new((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, (a.z + b.z) * 0.5)
}

/// Calculates the size of the box between two points.
fn size(a: PVec, b: PVec) -> PVec {
    PVec::new((b.x - a.x).abs(), (b.y - a.y).abs(), (b.z - a.z).abs())
}

pub fn glam_v(v: PVec) -> Vec3 {
    Vec3::new(v.x, v.y, v.z)
}

/// Converts a PVec to a Bevy Vec3.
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
            [top[3], top[2], top[1], top[0]],
            (top[3] - top[0]).cross(top[1] - top[0]).normalize_or_zero(),
        ),
        ([bot[0], bot[1], bot[2], bot[3]], Vec3::NEG_Y),
        ([top[0], bot[0], bot[1], top[1]], Vec3::NEG_Z),
        ([top[3], top[2], bot[2], bot[3]], Vec3::Z),
        ([top[0], top[3], bot[3], bot[0]], Vec3::NEG_X),
        ([top[1], bot[1], bot[2], top[2]], Vec3::X),
    ];
    for (mut corners, normal) in faces {
        if (corners[1] - corners[0])
            .cross(corners[2] - corners[0])
            .dot(normal)
            < 0.0
        {
            corners.reverse();
        }
        let base_index = positions.len() as u32;
        for corner in &corners {
            positions.push(corner.to_array());
            normals.push(normal.to_array());
            uvs.push(if normal.y.abs() > 0.5 {
                [corner.x / 2.0, corner.z / 2.0]
            } else if normal.x.abs() > 0.5 {
                [corner.z / 2.0, corner.y / 2.0]
            } else {
                [corner.x / 2.0, corner.y / 2.0]
            });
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
    let mut mesh = Mesh::new(
        PrimitiveTopology::TriangleList,
        RenderAssetUsages::MAIN_WORLD | RenderAssetUsages::RENDER_WORLD,
    )
    .with_inserted_attribute(Mesh::ATTRIBUTE_POSITION, positions)
    .with_inserted_attribute(Mesh::ATTRIBUTE_NORMAL, normals)
    .with_inserted_attribute(Mesh::ATTRIBUTE_UV_0, uvs)
    .with_inserted_indices(Indices::U32(indices));
    mesh.generate_tangents().expect("slope tangents");
    mesh
}

#[derive(Component)]
pub struct CourseTarget {
    pub index: usize,
    pub rest: Vec3,
    pub dead: bool,
}

#[cfg(test)]
mod tests {
    use super::*;
    use bevy::mesh::VertexAttributeValues;

    #[test]
    fn slope_faces_match_their_outward_normals() {
        for slope in kinetic_protocol::training_facility().slopes {
            let mesh = slope_mesh(&slope);
            let Some(VertexAttributeValues::Float32x3(positions)) =
                mesh.attribute(Mesh::ATTRIBUTE_POSITION)
            else {
                panic!("positions")
            };
            let Some(VertexAttributeValues::Float32x3(normals)) =
                mesh.attribute(Mesh::ATTRIBUTE_NORMAL)
            else {
                panic!("normals")
            };
            let Some(Indices::U32(indices)) = mesh.indices() else {
                panic!("indices")
            };
            for t in indices.chunks_exact(3) {
                let [a, b, c] = [t[0], t[1], t[2]].map(|i| Vec3::from_array(positions[i as usize]));
                let n = Vec3::from_array(normals[t[0] as usize]);
                assert!((b - a).cross(c - a).dot(n) > 0.0);
            }
        }
    }
}
