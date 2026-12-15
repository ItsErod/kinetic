//! KINETIC client. You spawn in the training hub. There is no menu wall.

#![deny(warnings)]

mod anim;
mod atmosphere;
mod audio;
mod camp;
mod facility;
mod hud;
mod input;
mod persist;
mod surface;
mod vfx;
mod viewmodel;
mod visual_review;
mod weapon_model;
mod world;

use std::time::SystemTime;

use bevy::prelude::*;
use bevy::window::{CursorGrabMode, CursorOptions};
use kinetic_protocol::{MapDef, Settings};
use kinetic_sim::{ExplosionEvent, HitEvent, ShotEvent, Simulation};

use persist::weapon_stamps;

/// Holds the main state of the game including simulation, map, settings, and asset paths.
#[derive(Resource)]
pub struct Game {
    pub sim: Simulation,
    pub map: MapDef,
    pub settings: Settings,
    pub fx: FxBus,
    pub asset_root: std::path::PathBuf,
    pub save_dir: std::path::PathBuf,
    pub weapon_stamps: Vec<SystemTime>,
}

#[derive(Default)]
pub struct FxBus {
    pub shots: Vec<ShotEvent>,
    pub hits: Vec<HitEvent>,
    pub explosions: Vec<ExplosionEvent>,
    pub grapple_spark: bool,
    pub slide_started: bool,
    pub reload_started: bool,
    pub reload_finished: bool,
}

/// Main entry point for setting up the Bevy application.
fn main() {
    App::new()
        .insert_resource(ClearColor(Color::srgb(0.22, 0.20, 0.17)))
        .add_plugins(
            DefaultPlugins
                .set(AssetPlugin {
                    file_path: absolute_asset_root(),
                    ..default()
                })
                .set(WindowPlugin {
                    primary_window: Some(Window {
                        title: "KINETIC 0.1.0".into(),
                        ..default()
                    }),
                    ..default()
                }),
        )
        .insert_resource(
            if std::env::var("KINETIC_RENDER_QUALITY").as_deref() == Ok("ultra") {
                bevy::pbr::DefaultOpaqueRendererMethod::deferred()
            } else {
                bevy::pbr::DefaultOpaqueRendererMethod::forward()
            },
        )
        .insert_resource(Time::<Fixed>::from_hz(128.0))
        .add_systems(Update, camp::animate_rain)
        .add_systems(Update, camp::animate_drones)
        .insert_resource(GlobalAmbientLight {
            color: Color::srgb(0.42, 0.48, 0.62),
            brightness: 70.0,
            ..default()
        })
        .add_systems(
            Startup,
            (
                boot,
                surface::boot,
                audio_boot,
                world::spawn,
                facility::spawn,
                camp::spawn,
                viewmodel::spawn,
                vfx::boot,
                hud::spawn,
                lock_cursor.run_if(visual_review::interactive),
            )
                .chain(),
        )
        .add_systems(
            FixedUpdate,
            input::simulate.run_if(visual_review::interactive),
        )
        .add_systems(
            Update,
            (
                input::look_and_buttons.run_if(visual_review::interactive),
                visual_review::capture.run_if(visual_review::enabled),
                viewmodel::capture_mouse,
                viewmodel::reload_feel,
                viewmodel::animate,
                viewmodel::arms_setup,
                viewmodel::arms_materials,
                viewmodel::arms_ik,
                viewmodel::arms_debug,
                audio::service,
                hud::draw,
                vfx::draw,
                reload_weapons,
            )
                .chain(),
        )
        .run();
}

/// Bevy resolves relative asset paths against the executable folder, so hand
/// it the absolute folder that persist::asset_root found from the working dir.
fn absolute_asset_root() -> String {
    let root = persist::asset_root();
    let root = if root.is_absolute() {
        root
    } else {
        std::env::current_dir()
            .map(|dir| dir.join(&root))
            .unwrap_or(root)
    };
    root.to_string_lossy().into_owned()
}

/// Initializes game resources such as input latch and Game struct.
fn boot(mut commands: Commands) {
    let (asset_root, save_dir, settings, sim, map) = persist::boot_sim();
    let weapon_stamps = weapon_stamps(&asset_root);
    commands.insert_resource(input::Latch {
        yaw: sim.player.yaw,
        ..input::Latch::default()
    });
    commands.insert_resource(Game {
        sim,
        map,
        settings,
        fx: FxBus::default(),
        asset_root,
        save_dir,
        weapon_stamps,
    });
}

/// Sets up audio resources by loading sound bank.
fn audio_boot(mut commands: Commands, mut assets: ResMut<Assets<AudioSource>>) {
    commands.insert_resource(audio::SoundBank::load(&mut assets));
}

/// Locks the cursor to prevent it from leaving the window.
fn lock_cursor(mut cursor: Query<&mut CursorOptions>) {
    for mut cursor in &mut cursor {
        cursor.visible = false;
        cursor.grab_mode = CursorGrabMode::Locked;
    }
}

/// Reloads weapons periodically if changes are detected.
fn reload_weapons(time: Res<Time>, mut game: ResMut<Game>, mut wait: Local<f32>) {
    *wait += time.delta_secs();
    if *wait < 0.5 {
        return;
    }
    *wait = 0.0;
    let stamps = weapon_stamps(&game.asset_root);
    if stamps == game.weapon_stamps {
        return;
    }
    let weapons = persist::load_weapons(&game.asset_root);
    if weapons.len() == game.sim.weapons.len() {
        game.sim.weapons = weapons;
        game.weapon_stamps = stamps;
    }
}
