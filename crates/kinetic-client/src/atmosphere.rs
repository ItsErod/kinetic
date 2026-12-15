//! Fixed-exposure facility lighting. Optional costly effects are opt-in.

use bevy::anti_alias::contrast_adaptive_sharpening::ContrastAdaptiveSharpening;
use bevy::anti_alias::smaa::Smaa;
use bevy::anti_alias::taa::TemporalAntiAliasing;
use bevy::asset::RenderAssetUsages;
use bevy::camera::{Exposure, Hdr};
use bevy::core_pipeline::tonemapping::Tonemapping;
use bevy::image::{CompressedImageFormats, ImageSampler, ImageType};
use bevy::light::{EnvironmentMapLight, FogVolume, LightProbe, Skybox, VolumetricFog};
use bevy::pbr::{
    ScreenSpaceAmbientOcclusion, ScreenSpaceAmbientOcclusionQualityLevel, ScreenSpaceReflections,
};
use bevy::post_process::bloom::{Bloom, BloomCompositeMode, BloomPrefilter};
use bevy::post_process::motion_blur::MotionBlur;
use bevy::prelude::*;
use bevy::render::render_resource::{
    Extent3d, TextureDataOrder, TextureDimension, TextureFormat, TextureViewDescriptor,
    TextureViewDimension,
};

/// Sets up the camera entity with HDR rendering and various post-processing effects based on quality settings.
pub fn camera(commands: &mut Commands, camera: Entity, images: &mut Assets<Image>, world: bool) {
    // Retrieves the render quality setting from environment variables.
    let quality = std::env::var("KINETIC_RENDER_QUALITY").unwrap_or_default();
    if world && quality == "ultra" {
        commands
            .entity(camera)
            .insert(bevy::core_pipeline::prepass::DeferredPrepass);
    }
    commands.entity(camera).insert((
        Hdr,
        Tonemapping::AgX,
        // Lower EV100 raises exposure: 0.8 stops lifts wet surfaces at dusk.
        Exposure { ev100: 8.4 },
        Msaa::Off,
        Bloom {
            intensity: 0.08,
            low_frequency_boost: 0.12,
            prefilter: BloomPrefilter {
                threshold: 1.2,
                threshold_softness: 0.35,
            },
            composite_mode: BloomCompositeMode::Additive,
            ..Bloom::NATURAL
        },
    ));
    if world && quality == "ultra" {
        commands.entity(camera).insert((
            TemporalAntiAliasing::default(),
            ContrastAdaptiveSharpening {
                enabled: true,
                sharpening_strength: 0.35,
                denoise: false,
            },
            MotionBlur {
                shutter_angle: 0.25,
                samples: 2,
            },
        ));
    } else {
        commands.entity(camera).insert(Smaa::default());
    }
    // Creates a hemispherical gradient skybox for outdoor environments.
    let environment = EnvironmentMapLight::hemispherical_gradient(
        images,
        Color::srgb(0.20, 0.23, 0.30),
        Color::srgb(0.45, 0.30, 0.20),
        Color::srgb(0.09, 0.10, 0.11),
    )
    .with_intensity(600.0);
    if world {
        commands.entity(camera).insert((
            Skybox {
                image: Some(images.add(overcast_sky())),
                brightness: 260.0,
                ..default()
            },
            DistanceFog {
                color: Color::srgb(0.075, 0.085, 0.11),
                directional_light_color: Color::srgb(0.85, 0.42, 0.22),
                directional_light_exponent: 12.0,
                // Retain roughly half the ridge contrast at 320 m. Local volumes
                // keep the camp floor moody without erasing the wall silhouette.
                falloff: FogFalloff::Exponential { density: 0.0022 },
            },
        ));
        if quality != "low" {
            commands.entity(camera).insert((
                ScreenSpaceAmbientOcclusion {
                    quality_level: ScreenSpaceAmbientOcclusionQualityLevel::High,
                    radius: 0.65,
                    ..default()
                },
                VolumetricFog {
                    step_count: if quality == "ultra" { 48 } else { 24 },
                    ambient_color: Color::srgb(0.30, 0.34, 0.45),
                    ambient_intensity: 0.04,
                    ..default()
                },
            ));
        }
        if quality == "ultra" {
            commands.entity(camera).insert(ScreenSpaceReflections {
                linear_steps: 24,
                // Include the near mirror puddles below the default roughness cutoff.
                min_perceptual_roughness: 0.0..0.03,
                ..default()
            });
        }
    }
    commands.entity(camera).insert(environment);
}

/// Called once during camera startup. Missing or invalid HDR data keeps the fallback.
pub fn hdri(
    commands: &mut Commands,
    camera: Entity,
    images: &mut Assets<Image>,
    asset_root: &std::path::Path,
) {
    let path = asset_root.join("hdri/industrial_sunset_02_puresky_2k.hdr");
    let panorama = std::fs::read(&path)
        .map_err(|error| error.to_string())
        .and_then(|bytes| Panorama::decode(&bytes));
    let panorama = match panorama {
        Ok(panorama) => panorama,
        Err(error) => {
            warn!(
                "HDRI unavailable at {}: {error}; using procedural sky",
                path.display()
            );
            return;
        }
    };
    // A 2K panorama supports 512 texels per face. Half floats keep both maps
    // under 17 MiB, including reflection mips, with no per-frame CPU work.
    let specular = images.add(panorama.cubemap(512, false));
    let diffuse = images.add(panorama.cubemap(32, true));
    commands.entity(camera).insert((
        Skybox {
            image: Some(specular.clone()),
            brightness: 260.0,
            ..default()
        },
        EnvironmentMapLight {
            diffuse_map: diffuse,
            specular_map: specular,
            intensity: 260.0,
            ..default()
        },
    ));
}

/// Represents a panorama loaded from an HDR file, used for creating cubemaps.
struct Panorama {
    width: usize,
    height: usize,
    pixels: Vec<Vec3>,
}

impl Panorama {
    fn decode(bytes: &[u8]) -> Result<Self, String> {
        let image = Image::from_buffer(
            bytes,
            ImageType::Extension("hdr"),
            CompressedImageFormats::NONE,
            false,
            ImageSampler::linear(),
            RenderAssetUsages::MAIN_WORLD,
        )
        .map_err(|error| error.to_string())?;
        let width = image.width() as usize;
        let height = image.height() as usize;
        if image.texture_descriptor.format != TextureFormat::Rgba32Float
            || width != height * 2
            || height < 2
        {
            return Err("expected a 2:1 floating-point HDR panorama".into());
        }
        let data = image.data.ok_or("HDR panorama has no CPU pixels")?;
        let mut pixels = Vec::with_capacity(width * height);
        let mut luminance = 0.0;
        let mut weights = 0.0;
        for (index, rgba) in data.chunks_exact(16).enumerate() {
            let channel = |offset| {
                f32::from_le_bytes(rgba[offset..offset + 4].try_into().expect("HDR channel"))
            };
            let color = Vec3::new(channel(0), channel(4), channel(8));
            if !color.is_finite() || color.min_element() < 0.0 {
                return Err("HDR panorama contains invalid radiance".into());
            }
            let row = index / width;
            if row < height / 2 {
                // Solid-angle weighted upper hemisphere, independent of resolution.
                let weight = (std::f32::consts::PI * (row as f32 + 0.5) / height as f32).sin();
                luminance += color.dot(Vec3::new(0.2126, 0.7152, 0.0722)) * weight;
                weights += weight;
            }
            pixels.push(color);
        }
        if pixels.len() != width * height {
            return Err("HDR panorama has incomplete pixels".into());
        }
        let exposure = 0.12 / (luminance / weights).max(0.0001);
        for (index, color) in pixels.iter_mut().enumerate() {
            let latitude = std::f32::consts::PI * ((index / width) as f32 + 0.5) / height as f32;
            // Pure-sky captures mirror the sky below the horizon. Replace that
            // bright bounce gradually with dark wet-ground radiance.
            let ground = 1.0 - 0.94 * (-latitude.cos() * 6.0).clamp(0.0, 1.0);
            // Cool the fill slightly while retaining the warm sunset and red camp accents.
            *color = (*color * Vec3::new(0.80, 0.88, 1.0) * exposure * ground)
                .min(Vec3::splat(60_000.0));
        }
        Ok(Self {
            width,
            height,
            pixels,
        })
    }

    fn sample(&self, direction: Vec3) -> Vec3 {
        let u = direction.z.atan2(direction.x) / std::f32::consts::TAU + 0.5;
        let v = direction.y.clamp(-1.0, 1.0).acos() / std::f32::consts::PI;
        let x = u * self.width as f32 - 0.5;
        let y = (v * self.height as f32 - 0.5).clamp(0.0, (self.height - 1) as f32);
        let x0 = x.floor() as i32;
        let y0 = y.floor() as usize;
        let pixel = |dx: i32, dy: usize| {
            self.pixels[(y0 + dy).min(self.height - 1) * self.width
                + (x0 + dx).rem_euclid(self.width as i32) as usize]
        };
        pixel(0, 0)
            .lerp(pixel(1, 0), x - x.floor())
            .lerp(pixel(0, 1).lerp(pixel(1, 1), x - x.floor()), y - y.floor())
    }

    fn cubemap(&self, size: u32, diffuse: bool) -> Image {
        let mip_count = if diffuse { 1 } else { size.ilog2() + 1 };
        let mut data = Vec::new();
        for mip in 0..mip_count {
            let edge = size >> mip;
            let mut level = Image::new(
                Extent3d {
                    width: edge,
                    height: edge,
                    depth_or_array_layers: 6,
                },
                TextureDimension::D2,
                vec![0; (edge * edge * 6 * 8) as usize],
                TextureFormat::Rgba16Float,
                RenderAssetUsages::RENDER_WORLD,
            );
            let samples = filter_samples(diffuse, mip, mip_count);
            for face in 0..6 {
                for y in 0..edge {
                    for x in 0..edge {
                        let normal = cube_direction(face, x, y, edge);
                        let color = if samples.is_empty() {
                            self.sample(normal)
                        } else {
                            let axis = if normal.y.abs() < 0.99 {
                                Vec3::Y
                            } else {
                                Vec3::X
                            };
                            let tangent = axis.cross(normal).normalize();
                            let bitangent = normal.cross(tangent);
                            let mut sum = Vec3::ZERO;
                            let mut weight = 0.0;
                            for sample in &samples {
                                let direction =
                                    tangent * sample.x + bitangent * sample.y + normal * sample.z;
                                let w = if diffuse { 1.0 } else { sample.z };
                                sum += self.sample(direction) * w;
                                weight += w;
                            }
                            sum / weight
                        };
                        level
                            .set_color_at_3d(
                                x,
                                y,
                                face,
                                Color::linear_rgb(color.x, color.y, color.z),
                            )
                            .expect("valid cubemap pixel");
                    }
                }
            }
            data.extend(level.data.expect("cubemap CPU pixels"));
        }
        let mut image = Image::new_uninit(
            Extent3d {
                width: size,
                height: size,
                depth_or_array_layers: 6,
            },
            TextureDimension::D2,
            TextureFormat::Rgba16Float,
            RenderAssetUsages::RENDER_WORLD,
        );
        image.data = Some(data);
        image.data_order = TextureDataOrder::MipMajor;
        image.texture_descriptor.mip_level_count = mip_count;
        image.texture_view_descriptor = Some(TextureViewDescriptor {
            dimension: Some(TextureViewDimension::Cube),
            ..default()
        });
        image.sampler = ImageSampler::linear();
        image
    }
}

/// Cosine-weighted diffuse convolution or GGX specular prefilter samples.
fn filter_samples(diffuse: bool, mip: u32, mip_count: u32) -> Vec<Vec3> {
    // Skips filtering if not diffuse and at base mip level.
    if !diffuse && mip == 0 {
        return Vec::new();
    }
    let count = if diffuse { 64_u32 } else { 32_u32 };
    // Calculates roughness based on current mip level.
    let roughness = mip as f32 / (mip_count - 1).max(1) as f32;
    // Computes alpha squared from roughness for specular calculations.
    let alpha_squared = roughness.powi(4);
    (0..count)
        .filter_map(|i| {
            let phi = std::f32::consts::TAU * i as f32 / count as f32;
            let xi = i.reverse_bits() as f32 / (u32::MAX as f32 + 1.0);
            let cos_theta = if diffuse {
                (1.0 - xi).sqrt()
            } else {
                ((1.0 - xi) / (1.0 + (alpha_squared - 1.0) * xi)).sqrt()
            };
            let sin_theta = (1.0 - cos_theta * cos_theta).max(0.0).sqrt();
            let half = Vec3::new(phi.cos() * sin_theta, phi.sin() * sin_theta, cos_theta);
            let direction = if diffuse {
                half
            } else {
                2.0 * half.z * half - Vec3::Z
            };
            (direction.z > 0.0).then_some(direction)
        })
        .collect()
}

/// Converts cube face and 2D coordinates to a normalized 3D direction.
fn cube_direction(face: u32, x: u32, y: u32, size: u32) -> Vec3 {
    let u = (x as f32 + 0.5) / size as f32 * 2.0 - 1.0;
    let v = (y as f32 + 0.5) / size as f32 * 2.0 - 1.0;
    match face {
        0 => Vec3::new(1.0, -v, -u),
        1 => Vec3::new(-1.0, -v, u),
        2 => Vec3::new(u, 1.0, v),
        3 => Vec3::new(u, -1.0, -v),
        4 => Vec3::new(u, -v, 1.0),
        _ => Vec3::new(-u, -v, -1.0),
    }
    .normalize()
}

/// Spawns light probes with specified properties in the scene.
pub fn height_fog(commands: &mut Commands, images: &mut Assets<Image>) {
    // Soft local bounce approximations, shared between three bounded facility bays.
    let bounce = EnvironmentMapLight::hemispherical_gradient(
        images,
        Color::srgb(0.43, 0.49, 0.54),
        Color::srgb(0.28, 0.23, 0.17),
        Color::srgb(0.10, 0.11, 0.12),
    )
    .with_intensity(600.0);
    for position in [
        Vec3::new(-16.0, 4.0, -16.0),
        Vec3::new(16.0, 4.0, 3.0),
        Vec3::new(6.0, 3.0, 8.0),
    ] {
        commands.spawn((
            LightProbe {
                falloff: Vec3::splat(0.4),
            },
            bounce.clone(),
            Transform::from_translation(position).with_scale(Vec3::new(18.0, 12.0, 24.0)),
        ));
    }
    // One bounded density volume with exponential falloff above the valley floor.
    // No overlapping transparent planes or per-particle overdraw.
    let pixels: Vec<u8> = (0..64)
        .map(|y| (255.0 * (-(y as f32) / 13.0).exp()) as u8)
        .collect();
    let mut density = Image::new(
        Extent3d {
            width: 1,
            height: 64,
            depth_or_array_layers: 1,
        },
        TextureDimension::D3,
        pixels,
        TextureFormat::R8Unorm,
        RenderAssetUsages::RENDER_WORLD,
    );
    density.sampler = ImageSampler::linear();
    commands.spawn((
        FogVolume {
            density_texture: Some(images.add(density)),
            density_factor: 0.028,
            fog_color: Color::srgb(0.68, 0.58, 0.43),
            scattering: 0.3,
            absorption: 0.08,
            light_intensity: 0.4,
            ..default()
        },
        Transform::from_xyz(0.0, 4.0, 165.0).with_scale(Vec3::new(100.0, 24.0, 410.0)),
    ));
}

/// Defines the size of the cube map faces.
fn overcast_sky() -> Image {
    // Defines the size of the cube map faces for overcast sky.
    let size = 64;
    let mut pixels = Vec::with_capacity(size * size * 6 * 4);
    for face in 0..6 {
        for y in 0..size {
            for x in 0..size {
                let d = cube_direction(face, x as u32, y as u32, size as u32);
                // Calculates high value based on y component of direction.
                let high = d.y.max(0.0).sqrt();
                let clouds =
                    ((d.x * 8.0 + (d.z * 5.0).sin()).sin() * (d.z * 7.0 + d.y * 4.0).cos() * 0.5
                        + 0.5)
                        * 0.08;

                // Defines color below horizon for sky.
                let below = Vec3::new(0.02, 0.02, 0.03);

                let gradient = [
                    0.55 + (0.06 - 0.55) * high,
                    0.26 + (0.08 - 0.26) * high,
                    0.15 + (0.13 - 0.15) * high,
                ];
                let color = if d.y >= 0.0 {
                    Vec3::new(gradient[0], gradient[1], gradient[2]) + Vec3::splat(clouds * high)
                } else {
                    below
                };
                pixels.extend([
                    (color.x * 255.0) as u8,
                    (color.y * 255.0) as u8,
                    (color.z * 255.0) as u8,
                    255,
                ]);
            }
        }
    }
    let mut image = Image::new(
        Extent3d {
            width: size as u32,
            height: size as u32,
            depth_or_array_layers: 6,
        },
        TextureDimension::D2,
        pixels,
        TextureFormat::Rgba8UnormSrgb,
        RenderAssetUsages::RENDER_WORLD,
    );
    image.texture_view_descriptor = Some(TextureViewDescriptor {
        dimension: Some(TextureViewDimension::Cube),
        ..default()
    });
    image.sampler = ImageSampler::linear();
    image
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn panorama_wraps_longitude_and_clamps_poles() {
        // Tests panorama sampling behavior around poles and longitude wrap.
        let panorama = Panorama {
            width: 4,
            height: 2,
            pixels: vec![
                Vec3::X,
                Vec3::Y,
                Vec3::Z,
                Vec3::ONE,
                Vec3::splat(2.0),
                Vec3::splat(2.0),
                Vec3::splat(2.0),
                Vec3::splat(2.0),
            ],
        };
        let left = panorama.sample(Vec3::new(-1.0, 0.0, -0.000001).normalize());
        let right = panorama.sample(Vec3::new(-1.0, 0.0, 0.000001).normalize());
        assert!((left - right).length() < 0.00001);
        assert_eq!(panorama.sample(Vec3::Y), Vec3::new(0.0, 0.5, 0.5));
        assert_eq!(panorama.sample(Vec3::NEG_Y), Vec3::splat(2.0));
        for (face, direction) in [
            Vec3::X,
            Vec3::NEG_X,
            Vec3::Y,
            Vec3::NEG_Y,
            Vec3::Z,
            Vec3::NEG_Z,
        ]
        .into_iter()
        .enumerate()
        {
            assert_eq!(cube_direction(face as u32, 0, 0, 1), direction);
        }
    }

    #[test]
    fn filtering_preserves_hdr_energy_and_complete_mip_layout() {
        let panorama = Panorama {
            width: 4,
            height: 2,
            pixels: vec![Vec3::new(4.0, 2.0, 0.5); 8],
        };
        for diffuse in [false, true] {
            let image = panorama.cubemap(8, diffuse);
            assert_eq!(image.texture_descriptor.format, TextureFormat::Rgba16Float);
            assert_eq!(
                image.texture_view_descriptor.as_ref().unwrap().dimension,
                Some(TextureViewDimension::Cube)
            );
            assert_eq!(
                image.texture_descriptor.mip_level_count,
                if diffuse { 1 } else { 4 }
            );
            let data = image.data.as_ref().unwrap();
            assert_eq!(
                data.len(),
                6 * 8 * if diffuse { 64 } else { 64 + 16 + 4 + 1 }
            );
            assert_eq!(
                image.get_color_at_3d(0, 0, 0).unwrap().to_linear(),
                LinearRgba::new(4.0, 2.0, 0.5, 1.0)
            );
            assert!(data.chunks_exact(8).all(|pixel| pixel == &data[..8]));
        }
    }

    #[test]
    fn radiance_loader_supports_hdr_and_rejects_bad_input() {
        let mut bytes = b"#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y 2 +X 4\n".to_vec();
        bytes.extend([128, 64, 32, 132].repeat(8));
        let panorama = Panorama::decode(&bytes).expect("valid Radiance HDR fixture");
        assert_eq!((panorama.width, panorama.height), (4, 2));
        assert!(panorama.pixels.iter().all(|pixel| pixel.is_finite()));
        assert!(panorama.sample(Vec3::Y).length() > panorama.sample(Vec3::NEG_Y).length() * 10.0);
        assert!(Panorama::decode(b"invalid HDR").is_err());
    }
}
