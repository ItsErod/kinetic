//! Shared PBR palette, mipmapped original textures, and chamfered modular meshes.

use std::collections::HashMap;

use bevy::asset::RenderAssetUsages;
use bevy::image::{
    CompressedImageFormats, ImageAddressMode, ImageFilterMode, ImageSampler,
    ImageSamplerDescriptor, ImageType,
};
use bevy::mesh::{Indices, VertexAttributeValues};
use bevy::prelude::*;
use bevy::render::render_resource::PrimitiveTopology;

use crate::Game;

/// Holds handles to various standard materials used in the game.
#[derive(Resource, Clone)]
pub struct Surfaces {
    pub concrete: Handle<StandardMaterial>,
    pub steel: Handle<StandardMaterial>,
    pub grip: Handle<StandardMaterial>,
    pub polymer: Handle<StandardMaterial>,
    pub gunmetal: Handle<StandardMaterial>,
    pub cyan: Handle<StandardMaterial>,
    pub amber: Handle<StandardMaterial>,
    pub red: Handle<StandardMaterial>,
    pub blue: Handle<StandardMaterial>,
    pub red_armor: Handle<StandardMaterial>,
    pub blue_armor: Handle<StandardMaterial>,
    pub paint: Handle<StandardMaterial>,
    pub grime: Handle<StandardMaterial>,
}

impl Surfaces {
    /// The overlay camera uses forward shading even when the world uses deferred SSR.
    pub fn forward_copy(&self, materials: &mut Assets<StandardMaterial>) -> Self {
        let mut palette = self.clone();
        // Iterates over all material handles to modify their rendering method.
        for handle in [
            &mut palette.concrete,
            &mut palette.steel,
            &mut palette.grip,
            &mut palette.polymer,
            &mut palette.gunmetal,
            &mut palette.cyan,
            &mut palette.amber,
            &mut palette.red,
            &mut palette.blue,
            &mut palette.red_armor,
            &mut palette.blue_armor,
            &mut palette.paint,
            &mut palette.grime,
        ] {
            // Retrieves the original material from the assets to clone and modify.
            let mut material = materials.get(&*handle).expect("shared material").clone();
            material.opaque_render_method = bevy::material::OpaqueRendererMethod::Forward;
            *handle = materials.add(material);
        }
        palette
    }
}

/// Initializes the Surfaces resource with textured materials.
pub fn boot(
    mut commands: Commands,
    game: Res<Game>,
    mut images: ResMut<Assets<Image>>,
    mut materials: ResMut<Assets<StandardMaterial>>,
) {
    let mut textured = |name: &str| {
        // Defines a closure to load texture images with specified parameters.
        let mut load = |suffix: &str, srgb| {
            let path = game
                .asset_root
                .join(format!("textures/{name}_{suffix}.png"));
            let bytes =
                std::fs::read(&path).unwrap_or_else(|err| panic!("{}: {err}", path.display()));
            let mut image = Image::from_buffer(
                &bytes,
                ImageType::Extension("png"),
                CompressedImageFormats::NONE,
                srgb,
                ImageSampler::Descriptor(ImageSamplerDescriptor {
                    address_mode_u: ImageAddressMode::Repeat,
                    address_mode_v: ImageAddressMode::Repeat,
                    mag_filter: ImageFilterMode::Linear,
                    min_filter: ImageFilterMode::Linear,
                    mipmap_filter: ImageFilterMode::Linear,
                    anisotropy_clamp: 8,
                    ..default()
                }),
                RenderAssetUsages::RENDER_WORLD,
            )
            .unwrap_or_else(|err| panic!("{}: {err}", path.display()));
            mipmaps(&mut image, srgb, suffix == "normal");
            images.add(image)
        };
        StandardMaterial {
            base_color_texture: Some(load("albedo", true)),
            normal_map_texture: Some(load("normal", false)),
            metallic_roughness_texture: Some(load("orm", false)),
            metallic: 1.0,
            perceptual_roughness: 1.0,
            ..default()
        }
    };
    let concrete = materials.add(textured("concrete"));
    let steel = materials.add(textured("steel"));
    let grip = materials.add(textured("grip"));
    let polymer = materials.add(textured("polymer"));
    let gunmetal = materials.add(textured("gunmetal"));
    let mut armor = materials.get(&steel).expect("steel material").clone();
    // Armor uses its own paint value rather than multiplying near-black steel albedo.
    armor.base_color_texture = None;
    armor.base_color = Color::srgb_u8(116, 42, 58);
    let red_armor = materials.add(armor.clone());
    armor.base_color = Color::srgb_u8(89, 120, 173);
    let blue_armor = materials.add(armor);
    commands.insert_resource(Surfaces {
        concrete,
        steel,
        grip,
        polymer,
        gunmetal,
        cyan: materials.add(emitter(
            Color::srgb_u8(92, 220, 239),
            LinearRgba::rgb(0.15, 5.0, 7.0),
        )),
        amber: materials.add(emitter(
            Color::srgb_u8(244, 174, 81),
            LinearRgba::rgb(5.0, 1.7, 0.18),
        )),
        red: materials.add(emitter(
            Color::srgb_u8(255, 75, 91),
            LinearRgba::rgb(9.0, 0.12, 0.28),
        )),
        blue: materials.add(emitter(
            Color::srgb_u8(110, 177, 255),
            LinearRgba::rgb(0.25, 2.5, 9.0),
        )),
        red_armor,
        blue_armor,
        paint: materials.add(StandardMaterial {
            base_color: Color::srgb_u8(214, 217, 205),
            perceptual_roughness: 0.82,
            ..default()
        }),
        grime: materials.add(StandardMaterial {
            base_color: Color::srgb_u8(35, 33, 29),
            perceptual_roughness: 0.95,
            ..default()
        }),
    });
}

/// Creates an emissive material with specified color and emission.
fn emitter(color: Color, emissive: LinearRgba) -> StandardMaterial {
    StandardMaterial {
        base_color: color,
        emissive,
        perceptual_roughness: 0.35,
        ..default()
    }
}

/// RGBA8 mip chain with linear-light albedo filtering and renormalized normals.
fn mipmaps(image: &mut Image, srgb: bool, normal: bool) {
    let mut width = image.width() as usize;
    let mut height = image.height() as usize;
    let mut level = image.data.take().expect("PNG pixels");
    assert_eq!(level.len(), width * height * 4);
    let mut data = level.clone();
    // Initializes the first level of mipmaps with the original image data.
    while width > 1 || height > 1 {
        let nw = (width / 2).max(1);
        let nh = (height / 2).max(1);
        let mut next = vec![0; nw * nh * 4];
        for y in 0..nh {
            for x in 0..nw {
                let mut rgba = [0.0_f32; 4];
                // Averages pixel values from the current level to create the next mipmap level.
                for dy in 0..2 {
                    for dx in 0..2 {
                        let offset = (((y * 2 + dy).min(height - 1)) * width
                            + (x * 2 + dx).min(width - 1))
                            * 4;
                        for c in 0..4 {
                            let value = level[offset + c] as f32 / 255.0;
                            rgba[c] += if srgb && c < 3 {
                                value.powf(2.2)
                            } else {
                                value
                            } * 0.25;
                        }
                    }
                }
                if normal {
                    // Normalizes the normal map vector and scales it for texture coordinates.
                    let n = (Vec3::new(rgba[0], rgba[1], rgba[2]) * 2.0 - Vec3::ONE)
                        .normalize_or_zero()
                        * 0.5
                        + Vec3::splat(0.5);
                    rgba[..3].copy_from_slice(&n.to_array());
                }
                for c in 0..4 {
                    let value = if srgb && c < 3 {
                        rgba[c].powf(1.0 / 2.2)
                    } else {
                        rgba[c]
                    };
                    next[(y * nw + x) * 4 + c] = (value * 255.0).round() as u8;
                }
            }
        }
        data.extend_from_slice(&next);
        level = next;
        width = nw;
        height = nh;
        image.texture_descriptor.mip_level_count += 1;
    }
    image.data = Some(data);
}

/// Caches mesh handles based on size, bevel, and tiling parameters.
#[derive(Default)]
pub struct MeshCache(HashMap<[u32; 5], Handle<Mesh>>);

impl MeshCache {
    pub fn panel(
        &mut self,
        meshes: &mut Assets<Mesh>,
        size: Vec3,
        bevel: f32,
        tile: f32,
    ) -> Handle<Mesh> {
        // Creates a unique key based on size, bevel, and tiling parameters.
        let key = [
            size.x.to_bits(),
            size.y.to_bits(),
            size.z.to_bits(),
            bevel.to_bits(),
            tile.to_bits(),
        ];
        self.0
            .entry(key)
            .or_insert_with(|| meshes.add(beveled_box(size, bevel, tile)))
            .clone()
    }
}

/// A true chamfered box: six faces, twelve edge strips, eight corner triangles.
pub fn beveled_box(size: Vec3, bevel: f32, tile: f32) -> Mesh {
    let h = size * 0.5;
    let b = bevel.min(h.min_element() * 0.45).max(0.00001);
    let inner = h - Vec3::splat(b);
    let mut faces: Vec<Vec<Vec3>> = Vec::new();
    for axis in 0..3 {
        let u = (axis + 1) % 3;
        let v = (axis + 2) % 3;
        for sign in [-1.0, 1.0] {
            let mut face = Vec::new();
            for (a, c) in [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)] {
                let mut p = Vec3::ZERO;
                p[axis] = h[axis] * sign;
                p[u] = inner[u] * a;
                p[v] = inner[v] * c;
                face.push(p);
            }
            faces.push(face);
        }
    }
    for axis in 0..3 {
        let u = (axis + 1) % 3;
        let v = (axis + 2) % 3;
        for su in [-1.0, 1.0] {
            for sv in [-1.0, 1.0] {
                let mut face = Vec::new();
                for (s, edge) in [(-1.0, false), (1.0, false), (1.0, true), (-1.0, true)] {
                    let mut p = Vec3::ZERO;
                    p[axis] = inner[axis] * s;
                    p[u] = if edge { inner[u] * su } else { h[u] * su };
                    p[v] = if edge { h[v] * sv } else { inner[v] * sv };
                    face.push(p);
                }
                faces.push(face);
            }
        }
    }
    for x in [-1.0, 1.0] {
        for y in [-1.0, 1.0] {
            for z in [-1.0, 1.0] {
                let sign = Vec3::new(x, y, z);
                faces.push(
                    (0..3)
                        .map(|axis| {
                            let mut p = inner;
                            p[axis] = h[axis];
                            p * sign
                        })
                        .collect(),
                );
            }
        }
    }
    let mut positions = Vec::new();
    let mut normals = Vec::new();
    let mut uvs = Vec::new();
    let mut indices = Vec::new();
    for mut face in faces {
        // Calculates the normal vector for the face.
        let mut n = (face[1] - face[0]).cross(face[2] - face[0]).normalize();
        // Finds the center of the face by averaging its vertices.
        let center = face.iter().copied().sum::<Vec3>() / face.len() as f32;
        // Checks if the normal points inward and reverses it if so.
        if n.dot(center) < 0.0 {
            face.reverse();
            n = -n;
        }
        let offset = positions.len() as u32;
        for p in &face {
            positions.push(p.to_array());
            normals.push(n.to_array());
            // Determines UV mapping based on the dominant axis of the normal.
            let uv = if n.y.abs() > 0.6 {
                Vec2::new(p.x, p.z)
            } else if n.x.abs() > 0.6 {
                Vec2::new(p.z, p.y)
            } else {
                Vec2::new(p.x, p.y)
            };
            uvs.push((uv / tile).to_array());
        }
        for i in 1..face.len() - 1 {
            indices.extend([offset, offset + i as u32, offset + i as u32 + 1]);
        }
    }
    let mut mesh = Mesh::new(
        PrimitiveTopology::TriangleList,
        RenderAssetUsages::default(),
    )
    .with_inserted_attribute(Mesh::ATTRIBUTE_POSITION, positions)
    .with_inserted_attribute(Mesh::ATTRIBUTE_NORMAL, normals)
    .with_inserted_attribute(Mesh::ATTRIBUTE_UV_0, uvs)
    .with_inserted_indices(Indices::U32(indices));
    mesh.generate_tangents().expect("chamfer UV tangents");
    mesh
}

/// Match texel density to physical dimensions on the unchanged collision shell.
pub fn tiled_box(size: Vec3) -> Mesh {
    let mut mesh = Mesh::from(Cuboid::from_size(size));
    let Some(VertexAttributeValues::Float32x3(positions)) =
        mesh.attribute(Mesh::ATTRIBUTE_POSITION)
    else {
        unreachable!()
    };
    let Some(VertexAttributeValues::Float32x3(normals)) = mesh.attribute(Mesh::ATTRIBUTE_NORMAL)
    else {
        unreachable!()
    };
    let uvs: Vec<[f32; 2]> = positions
        .iter()
        .zip(normals)
        .map(|(p, n)| {
            if n[1].abs() > 0.5 {
                [p[0] / 2.0, p[2] / 2.0]
            } else if n[0].abs() > 0.5 {
                [p[2] / 2.0, p[1] / 2.0]
            } else {
                [p[0] / 2.0, p[1] / 2.0]
            }
        })
        .collect();
    mesh.insert_attribute(Mesh::ATTRIBUTE_UV_0, uvs);
    mesh.generate_tangents().expect("box tangents");
    mesh
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn shipped_textures_decode_with_complete_mip_chains() {
        let root = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../assets/textures");
        for material in ["concrete", "steel", "grip", "polymer", "gunmetal"] {
            for suffix in ["albedo", "normal", "orm"] {
                let bytes = std::fs::read(root.join(format!("{material}_{suffix}.png")))
                    .expect("bundled texture");
                let srgb = suffix == "albedo";
                let mut image = Image::from_buffer(
                    &bytes,
                    ImageType::Extension("png"),
                    CompressedImageFormats::NONE,
                    srgb,
                    ImageSampler::default(),
                    RenderAssetUsages::default(),
                )
                .expect("RGBA PNG");
                assert_eq!((image.width(), image.height()), (512, 512));
                mipmaps(&mut image, srgb, suffix == "normal");
                assert_eq!(image.texture_descriptor.mip_level_count, 10);
                let expected: usize = (0..10).map(|mip| (512 >> mip) * (512 >> mip) * 4).sum();
                assert_eq!(image.data.as_ref().expect("pixels").len(), expected);
                if suffix == "normal" {
                    for pixel in image.data.as_ref().expect("normals").chunks_exact(4) {
                        let n = Vec3::new(pixel[0] as f32, pixel[1] as f32, pixel[2] as f32)
                            / 127.5
                            - Vec3::ONE;
                        assert!(
                            (n.length() - 1.0).abs() < 0.025,
                            "normal must stay normalized at every mip"
                        );
                    }
                }
            }
        }
    }

    #[test]
    fn chamfers_have_outward_winding_and_stay_in_bounds() {
        let mesh = beveled_box(Vec3::new(2.0, 3.0, 4.0), 0.1, 2.0);
        let Some(VertexAttributeValues::Float32x3(vertices)) =
            mesh.attribute(Mesh::ATTRIBUTE_POSITION)
        else {
            panic!("positions")
        };
        let Some(Indices::U32(indices)) = mesh.indices() else {
            panic!("indices")
        };
        for triangle in indices.chunks_exact(3) {
            let [a, b, c] = [triangle[0], triangle[1], triangle[2]]
                .map(|i| Vec3::from_array(vertices[i as usize]));
            assert!((b - a).cross(c - a).dot((a + b + c) / 3.0) > 0.0);
        }
        assert!(vertices
            .iter()
            .all(|p| p[0].abs() <= 1.0 && p[1].abs() <= 1.5 && p[2].abs() <= 2.0));
        assert!(mesh.attribute(Mesh::ATTRIBUTE_TANGENT).is_some());
    }
}
