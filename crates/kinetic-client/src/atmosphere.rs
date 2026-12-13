//! Fixed-exposure facility lighting. Optional costly effects are opt-in.

use bevy::anti_alias::contrast_adaptive_sharpening::ContrastAdaptiveSharpening;
use bevy::anti_alias::smaa::Smaa;
use bevy::anti_alias::taa::TemporalAntiAliasing;
use bevy::asset::RenderAssetUsages;
use bevy::camera::{Exposure, Hdr};
use bevy::core_pipeline::tonemapping::Tonemapping;
use bevy::image::ImageSampler;
use bevy::light::{EnvironmentMapLight, FogVolume, LightProbe, Skybox, VolumetricFog};
use bevy::pbr::{
    ScreenSpaceAmbientOcclusion, ScreenSpaceAmbientOcclusionQualityLevel, ScreenSpaceReflections,
};
use bevy::post_process::bloom::{Bloom, BloomCompositeMode, BloomPrefilter};
use bevy::post_process::motion_blur::MotionBlur;
use bevy::prelude::*;
use bevy::render::render_resource::{
    Extent3d, TextureDimension, TextureFormat, TextureViewDescriptor, TextureViewDimension,
};

pub fn camera(commands: &mut Commands, camera: Entity, images: &mut Assets<Image>, world: bool) {
    let quality = std::env::var("KINETIC_RENDER_QUALITY").unwrap_or_default();
    if world && quality == "ultra" {
        commands
            .entity(camera)
            .insert(bevy::core_pipeline::prepass::DeferredPrepass);
    }
    commands.entity(camera).insert((
        Hdr,
        Tonemapping::AgX,
        Exposure { ev100: 9.2 },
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
    let environment = EnvironmentMapLight::hemispherical_gradient(
        images,
        Color::srgb(0.20, 0.23, 0.30),
        Color::srgb(0.45, 0.30, 0.20),
        Color::srgb(0.09, 0.10, 0.11),
    )
    .with_intensity(420.0);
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

pub fn height_fog(commands: &mut Commands, images: &mut Assets<Image>) {
    // Soft local bounce approximations, shared between three bounded facility bays.
    let bounce = EnvironmentMapLight::hemispherical_gradient(
        images,
        Color::srgb(0.43, 0.49, 0.54),
        Color::srgb(0.28, 0.23, 0.17),
        Color::srgb(0.10, 0.11, 0.12),
    )
    .with_intensity(420.0);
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

fn overcast_sky() -> Image {
    let size = 64;
    let mut pixels = Vec::with_capacity(size * size * 6 * 4);
    for face in 0..6 {
        for y in 0..size {
            for x in 0..size {
                let u = (x as f32 + 0.5) / size as f32 * 2.0 - 1.0;
                let v = (y as f32 + 0.5) / size as f32 * 2.0 - 1.0;
                let d = match face {
                    0 => Vec3::new(1.0, -v, -u),
                    1 => Vec3::new(-1.0, -v, u),
                    2 => Vec3::new(u, 1.0, v),
                    3 => Vec3::new(u, -1.0, -v),
                    4 => Vec3::new(u, -v, 1.0),
                    _ => Vec3::new(-u, -v, -1.0),
                }
                .normalize();
                let high = d.y.max(0.0).sqrt();
                let clouds =
                    ((d.x * 8.0 + (d.z * 5.0).sin()).sin() * (d.z * 7.0 + d.y * 4.0).cos() * 0.5
                        + 0.5)
                        * 0.08;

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
