//! Muzzle flash, tracers, brass, smoke, sparks, grapple cable, ghost, speed lines.

use bevy::prelude::*;
use kinetic_protocol::TargetKind;

use crate::world::CourseTarget;
use crate::Game;

/// Holds asset handles for various visual effects.
#[derive(Resource)]
pub struct FxAssets {
    cube: Handle<Mesh>,
    tracer_mat: Handle<StandardMaterial>,
    flash_mat: Handle<StandardMaterial>,
    smoke_mat: Handle<StandardMaterial>,
    spark_mat: Handle<StandardMaterial>,
    brass_mat: Handle<StandardMaterial>,
    line_mat: Handle<StandardMaterial>,
}

/// Component to track the remaining lifetime of an effect.
#[derive(Component)]
pub(crate) struct Lifetime {
    life: f32,
}

#[derive(Component)]
pub(crate) struct Drift {
    vel: Vec3,
    spin: f32,
}

/// Component marking entities as part of a grapple cable.
#[derive(Component)]
pub(crate) struct Cable;

/// Component marking entities as ghost bodies.
#[derive(Component)]
pub(crate) struct GhostBody;

/// Private component for speed line effects.
#[derive(Component)]
struct SpeedLine;

/// Initializes visual effect assets and entities.
pub fn boot(
    mut commands: Commands,
    mut meshes: ResMut<Assets<Mesh>>,
    mut materials: ResMut<Assets<StandardMaterial>>,
) {
    // Creates a unit cube mesh resource for reusability across different effects.
    let cube = meshes.add(Cuboid::new(1.0, 1.0, 1.0));
    let cable_mat = materials.add(glow(
        Color::srgb(0.3, 0.95, 1.0),
        LinearRgba::rgb(0.0, 10.0, 14.0),
    ));
    let ghost_mat = materials.add(StandardMaterial {
        base_color: Color::srgba(0.35, 0.9, 1.0, 0.28),
        emissive: LinearRgba::rgb(0.0, 3.0, 5.0),
        alpha_mode: AlphaMode::Blend,
        cull_mode: None,
        ..default()
    });
    commands.spawn((
        Cable,
        Mesh3d(cube.clone()),
        MeshMaterial3d(cable_mat.clone()),
        Transform::default(),
        Visibility::Hidden,
    ));
    commands.spawn((
        GhostBody,
        Mesh3d(cube.clone()),
        MeshMaterial3d(ghost_mat.clone()),
        Transform::from_scale(Vec3::new(0.45, 1.7, 0.45)),
        Visibility::Hidden,
    ));
    commands.insert_resource(FxAssets {
        cube,
        tracer_mat: materials.add(glow(
            Color::srgb(1.0, 0.82, 0.45),
            LinearRgba::rgb(8.0, 4.0, 0.6),
        )),
        flash_mat: materials.add(glow(
            Color::srgb(1.0, 0.9, 0.6),
            LinearRgba::rgb(18.0, 12.0, 4.0),
        )),
        smoke_mat: materials.add(StandardMaterial {
            base_color: Color::srgba(0.75, 0.75, 0.75, 0.25),
            alpha_mode: AlphaMode::Blend,
            unlit: true,
            cull_mode: None,
            ..default()
        }),
        spark_mat: materials.add(glow(
            Color::srgb(1.0, 0.75, 0.3),
            LinearRgba::rgb(10.0, 5.0, 0.4),
        )),
        brass_mat: materials.add(StandardMaterial {
            base_color: Color::srgb(0.85, 0.62, 0.28),
            metallic: 0.9,
            perceptual_roughness: 0.3,
            ..default()
        }),
        line_mat: materials.add(StandardMaterial {
            base_color: Color::srgba(0.8, 0.95, 1.0, 0.35),
            emissive: LinearRgba::rgb(0.4, 1.2, 1.6),
            alpha_mode: AlphaMode::Blend,
            ..default()
        }),
    });
}

/// Creates a glowing material with specified color and emissive properties.
fn glow(color: Color, emissive: LinearRgba) -> StandardMaterial {
    StandardMaterial {
        base_color: color,
        emissive,
        ..default()
    }
}

/// Spawns and updates visual effects based on game state.
pub(crate) fn draw(
    mut commands: Commands,
    mut game: ResMut<Game>,
    assets: Option<Res<FxAssets>>,
    time: Res<Time>,
    mut cable: Query<(&mut Transform, &mut Visibility), With<Cable>>,
    mut ghost: Query<(&mut Transform, &mut Visibility), (With<GhostBody>, Without<Cable>)>,
    mut targets: Query<
        (&mut CourseTarget, &mut Transform, &mut Visibility),
        (Without<Cable>, Without<GhostBody>),
    >,
    mut lifetimes: Query<
        (Entity, &mut Lifetime, &mut Transform, Option<&Drift>),
        (Without<Cable>, Without<GhostBody>, Without<CourseTarget>),
    >,
    mut lines: Local<f32>,
) {
    // Checks if FxAssets are available; exits early if not.
    let Some(assets) = assets else { return };
    let dt = time.delta_secs();
    let origin_eye = game.sim.player.pos + Vec3::Y * game.sim.eye_height();
    // Calculates the player's eye position based on their position and eye height.
    let look = look_dir(game.sim.player.yaw, game.sim.player.pitch);

    for shot in game.fx.shots.iter().take(8) {
        let origin = if shot.hitscan {
            shot.origin
        } else {
            origin_eye + look * 0.4
        };
        spawn_span(
            &mut commands,
            &assets,
            assets.flash_mat.clone(),
            origin,
            Vec3::splat(0.08),
            0.035,
            Vec3::ZERO,
        );
        // Conditionally spawns tracer and brass effects if the shot is hitscan.
        if shot.hitscan {
            let end = shot.end;
            let delta = end - origin;
            let len = delta.length().max(0.05);
            let mid = origin + delta * 0.5;
            let rot = Quat::from_rotation_arc(Vec3::Y, delta.normalize_or_zero());
            commands.spawn((
                Mesh3d(assets.cube.clone()),
                MeshMaterial3d(assets.tracer_mat.clone()),
                Transform::from_translation(mid)
                    .with_rotation(rot)
                    .with_scale(Vec3::new(0.012, len, 0.012)),
                Lifetime { life: 0.05 },
            ));
            let right = Vec3::Y.cross(look).normalize_or_zero();
            commands.spawn((
                Mesh3d(assets.cube.clone()),
                MeshMaterial3d(assets.brass_mat.clone()),
                Transform::from_translation(origin + right * 0.12 + Vec3::Y * -0.05)
                    .with_scale(Vec3::new(0.012, 0.028, 0.012)),
                Lifetime { life: 1.1 },
                Drift {
                    vel: right * 2.2 + Vec3::Y * 1.6 - look * 0.4,
                    spin: 14.0,
                },
            ));
            for i in 0..3 {
                let lift = Vec3::Y * (0.3 + i as f32 * 0.15);
                commands.spawn((
                    Mesh3d(assets.cube.clone()),
                    MeshMaterial3d(assets.smoke_mat.clone()),
                    Transform::from_translation(origin + look * 0.2).with_scale(Vec3::splat(0.04)),
                    Lifetime { life: 0.4 },
                    Drift {
                        vel: lift + right * (i as f32 - 1.0) * 0.2,
                        spin: 0.0,
                    },
                ));
            }
        }
    }
    for hit in &game.fx.hits {
        for i in 0..6 {
            let angle = i as f32 * 1.05;
            let dir = Vec3::new(angle.cos(), 0.6, angle.sin()).normalize();
            spawn_span(
                &mut commands,
                &assets,
                assets.spark_mat.clone(),
                hit.point,
                Vec3::splat(0.03),
                0.18,
                dir * 4.0,
            );
        }
    }
    for boom in &game.fx.explosions {
        spawn_span(
            &mut commands,
            &assets,
            assets.flash_mat.clone(),
            boom.pos,
            Vec3::splat(0.6),
            0.12,
            Vec3::ZERO,
        );
        for i in 0..8 {
            let angle = i as f32 * 0.8;
            let dir = Vec3::new(angle.cos(), 0.4, angle.sin());
            spawn_span(
                &mut commands,
                &assets,
                assets.spark_mat.clone(),
                boom.pos,
                Vec3::splat(0.06),
                0.28,
                dir * 6.0,
            );
        }
    }
    if game.fx.grapple_spark {
        if let Some(anchor) = game.sim.grapple_anchor() {
            spawn_span(
                &mut commands,
                &assets,
                assets.spark_mat.clone(),
                anchor,
                Vec3::splat(0.08),
                0.12,
                Vec3::Y,
            );
        }
    }

    if let Ok((mut transform, mut visibility)) = cable.single_mut() {
        if let Some(anchor) = game.sim.grapple_anchor() {
            let start = origin_eye + look * 0.35 + Vec3::Y.cross(look).normalize_or_zero() * 0.1;
            let delta = anchor - start;
            let len = delta.length().max(0.05);
            *transform = Transform::from_translation(start + delta * 0.5)
                .with_rotation(Quat::from_rotation_arc(Vec3::Y, delta.normalize_or_zero()))
                .with_scale(Vec3::new(0.02, len, 0.02));
            *visibility = Visibility::Visible;
        } else {
            *visibility = Visibility::Hidden;
        }
    }

    if let Ok((mut transform, mut visibility)) = ghost.single_mut() {
        if game.sim.gauntlet.active {
            if let Some(frame) = game
                .sim
                .pb
                .as_ref()
                .and_then(|pb| pb.sample(game.sim.gauntlet.time))
            {
                let pos = Vec3::from_array(frame.position) + Vec3::Y * 0.85;
                *transform = Transform::from_translation(pos)
                    .with_rotation(Quat::from_rotation_y(frame.yaw))
                    .with_scale(Vec3::new(0.42, 1.65, 0.42));
                *visibility = Visibility::Visible;
            } else {
                *visibility = Visibility::Hidden;
            }
        } else {
            *visibility = Visibility::Hidden;
        }
    }

    for (mut target, mut transform, mut visibility) in &mut targets {
        let Some(state) = game.sim.world.targets.get(target.index) else {
            continue;
        };
        let rise = if state.kind == TargetKind::Popup {
            (state.popup - 1.0) * 1.6
        } else {
            0.0
        };
        transform.translation = target.rest + Vec3::Y * rise;
        // Checks if the target has been hit and is not already dead.
        if state.hit && !target.dead {
            target.dead = true;
            *visibility = Visibility::Hidden;
            // Loops to create 8 sparks in different directions after hitting the target.
            for i in 0..8 {
                // Calculates the angle for each spark direction.
                let angle = i as f32;
                // Creates a normalized direction vector for the spark.
                let dir = Vec3::new(angle.cos(), 1.0, angle.sin()).normalize();
                spawn_span(
                    &mut commands,
                    &assets,
                    assets.spark_mat.clone(),
                    target.rest,
                    Vec3::splat(0.05),
                    0.35,
                    dir * 3.5,
                );
            }
        }
        // Checks if the target was previously dead but no longer is.
        if !state.hit && target.dead {
            target.dead = false;
            *visibility = Visibility::Inherited;
        }
    }

    let mut doomed = Vec::new();
    for (entity, mut life, mut transform, drift) in &mut lifetimes {
        life.life -= dt;
        if life.life <= 0.0 {
            doomed.push(entity);
            continue;
        }
        // Checks if there is a drift component attached to the entity.
        if let Some(drift) = drift {
            transform.translation += drift.vel * dt;
            transform.rotate_y(drift.spin * dt);
            // Smoke and brass fall. The drift vel is not stored mutably, so gravity is
            // approximated by a downward nudge on the translation for long-lived bits.
            if life.life < 0.9 {
                transform.translation.y -= dt * 1.4;
            }
        }
    }
    // Despawns all entities marked as doomed.
    for entity in doomed {
        commands.entity(entity).despawn();
    }

    let speed = game.sim.horizontal_speed();
    *lines -= dt;
    if speed > 13.0 && *lines <= 0.0 {
        *lines = 0.05;
        // Determines the side direction perpendicular to the look vector.
        let side = Vec3::Y.cross(look).normalize_or_zero();
        let offset = side
            * (if time.elapsed_secs().sin() > 0.0 {
                0.7
            } else {
                -0.7
            });
        commands.spawn((
            SpeedLine,
            Mesh3d(assets.cube.clone()),
            MeshMaterial3d(assets.line_mat.clone()),
            Transform::from_translation(origin_eye + look * 2.0 + offset)
                .with_scale(Vec3::new(0.02, 0.02, 1.4)),
            Lifetime { life: 0.18 },
            Drift {
                vel: -look * speed,
                spin: 0.0,
            },
        ));
    }

    game.fx.shots.clear();
    game.fx.hits.clear();
    game.fx.explosions.clear();
    game.fx.grapple_spark = false;
    game.fx.slide_started = false;
    game.fx.reload_started = false;
    game.fx.reload_finished = false;
}

/// Spawns a spark effect at a given position with specified parameters.
fn spawn_span(
    commands: &mut Commands,
    assets: &FxAssets,
    material: Handle<StandardMaterial>,
    pos: Vec3,
    scale: Vec3,
    life: f32,
    vel: Vec3,
) {
    commands.spawn((
        Mesh3d(assets.cube.clone()),
        MeshMaterial3d(material),
        Transform::from_translation(pos).with_scale(scale),
        Lifetime { life },
        Drift { vel, spin: 6.0 },
    ));
}

/// Ends the look_dir function.
fn look_dir(yaw: f32, pitch: f32) -> Vec3 {
    let cp = pitch.cos();
    Vec3::new(yaw.sin() * cp, pitch.sin(), yaw.cos() * cp)
}
