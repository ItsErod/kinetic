//! Opt-in deterministic render tour: `kinetic --visual-review`.
//! Saves actual GPU frames without modifying authored maps or player settings.

use bevy::app::AppExit;
use bevy::prelude::*;
use bevy::render::view::screenshot::{save_to_disk, Screenshot};

use crate::{input::Latch, Game};

pub fn enabled() -> bool {
    std::env::args().any(|arg| arg == "--visual-review")
}

pub fn interactive() -> bool {
    !enabled()
}

pub fn capture(
    mut commands: Commands,
    mut game: ResMut<Game>,
    mut latch: ResMut<Latch>,
    mut frame: Local<u32>,
    mut exit: MessageWriter<AppExit>,
) {
    // The sim is paused only in this explicitly selected review mode.
    const VIEWS: [(&str, [f32; 3], f32, f32, usize); 8] = [
        ("01-hub-smg", [0.0, 0.05, 6.0], 0.0, 0.05, 0),
        (
            "02-range-carbine",
            [-16.4, 0.05, -10.0],
            std::f32::consts::PI,
            0.02,
            1,
        ),
        ("03-parkour-pistol", [16.4, 0.05, -3.0], 0.0, 0.13, 2),
        ("04-grenade", [0.0, 0.05, 6.0], 0.0, -0.15, 3),
        ("05-canyon", [0.0, 0.05, 118.0], 0.0, 0.04, 0),
        ("06-slide", [0.0, -1.8, 184.0], 0.0, -0.07, 1),
        ("07-grapple", [0.0, 0.05, 246.0], 0.0, 0.25, 0),
        ("08-threat", [1.35, 0.05, 39.0], 0.0, -0.08, 2),
    ];
    // Let the first material pipelines compile before collecting evidence.
    let tour_frame = frame.saturating_sub(240);
    let index = (tour_frame / 180) as usize;
    if index >= VIEWS.len() {
        exit.write(AppExit::Success);
        return;
    }
    let (name, position, yaw, pitch, weapon) = VIEWS[index];
    game.sim.player.pos = Vec3::from_array(position);
    game.sim.active = weapon;
    latch.yaw = yaw;
    latch.pitch = pitch;
    if *frame >= 240 && tour_frame % 180 == 120 {
        let directory =
            std::env::var("KINETIC_CAPTURE_DIR").unwrap_or_else(|_| "target/visual-review".into());
        std::fs::create_dir_all(&directory).expect("capture directory");
        let path = std::path::Path::new(&directory).join(format!("{name}.png"));
        commands
            .spawn(Screenshot::primary_window())
            .observe(save_to_disk(path));
    }
    *frame += 1;
}
