//! Opt-in deterministic render tour: `kinetic --visual-review`.
//! Saves actual GPU frames without modifying authored maps or player settings.
//! The later views freeze first-person animation states (aim, reload, inspect,
//! slide fire, sprint) so the procedural rig can be reviewed from stills.

use bevy::app::AppExit;
use bevy::prelude::*;
use bevy::render::view::screenshot::{save_to_disk, Screenshot};
use kinetic_sim::Locomotion;

use crate::viewmodel::Feel;
use crate::{input::Latch, Game};

/// Checks if the visual review mode is enabled by checking command-line arguments.
pub fn enabled() -> bool {
    std::env::args().any(|arg| arg == "--visual-review")
}

/// Determines if the game should be interactive based on whether visual review mode is not enabled.
pub fn interactive() -> bool {
    !enabled()
}

#[derive(Clone, Copy, PartialEq)]
enum Pose {
    Plain,
    Aim,
    Reload(f32),
    Inspect(f32),
    SlideFire,
    Sprint,
}

/// Defines a type alias for a view configuration used in the visual review process.
type View = (&'static str, [f32; 3], f32, f32, usize, Pose);

/// Captures screenshots of the game from predefined viewpoints during the visual review process.
pub fn capture(
    mut commands: Commands,
    mut game: ResMut<Game>,
    mut latch: ResMut<Latch>,
    mut feel: Option<ResMut<Feel>>,
    mut frame: Local<u32>,
    mut exit: MessageWriter<AppExit>,
) {
    use std::f32::consts::PI;
    // The sim is paused only in this explicitly selected review mode.
    const HUB: [f32; 3] = [0.0, 0.05, 6.0];
    const VIEWS: [View; 16] = [
        ("01-hub-smg", HUB, 0.0, 0.05, 0, Pose::Plain),
        (
            "15-camp-west",
            [-22.0, 0.05, 12.0],
            -PI / 2.0,
            0.04,
            0,
            Pose::Plain,
        ),
        (
            "16-camp-east",
            [22.0, 0.05, 18.0],
            0.7,
            0.06,
            2,
            Pose::Plain,
        ),
        (
            "02-range-carbine",
            [-16.4, 0.05, -10.0],
            PI,
            0.02,
            1,
            Pose::Plain,
        ),
        (
            "03-parkour-pistol",
            [16.4, 0.05, -3.0],
            0.0,
            0.13,
            2,
            Pose::Plain,
        ),
        ("04-grenade", HUB, 0.0, -0.15, 3, Pose::Plain),
        ("05-canyon", [0.0, 0.05, 118.0], 0.0, 0.04, 0, Pose::Plain),
        ("06-slide", [0.0, -1.8, 184.0], 0.0, -0.07, 1, Pose::Plain),
        ("07-grapple", [0.0, 0.05, 246.0], 0.0, 0.25, 0, Pose::Plain),
        ("08-threat", [1.35, 0.05, 39.0], 0.0, -0.08, 2, Pose::Plain),
        ("09-anim-aim-carbine", HUB, 0.0, 0.05, 1, Pose::Aim),
        (
            "10-anim-reload-carbine",
            HUB,
            0.0,
            0.05,
            1,
            Pose::Reload(0.3),
        ),
        ("11-anim-inspect-smg", HUB, 0.0, 0.05, 0, Pose::Inspect(0.3)),
        (
            "12-anim-inspect-flip-smg",
            HUB,
            0.0,
            0.05,
            0,
            Pose::Inspect(0.52),
        ),
        ("13-anim-slide-fire-smg", HUB, 0.0, 0.0, 0, Pose::SlideFire),
        ("14-anim-sprint-pistol", HUB, 0.0, 0.05, 2, Pose::Sprint),
    ];
    // Let the first material pipelines compile before collecting evidence.
    let tour_frame = frame.saturating_sub(240);
    // Calculates the index of the current view based on the adjusted frame count.
    let index = (tour_frame / 180) as usize;
    // Checks if the current view index exceeds the number of defined views to end the tour.
    if index >= VIEWS.len() {
        exit.write(AppExit::Success);
        return;
    }
    let (name, position, yaw, pitch, weapon, pose) = VIEWS[index];
    let sim = &mut game.sim;
    sim.player.pos = Vec3::from_array(position);
    sim.active = weapon;
    sim.swap = 0.0;
    sim.ads = if pose == Pose::Aim { 1.0 } else { 0.0 };
    sim.reload = match pose {
        Pose::Reload(u) => sim
            .weapons
            .get(weapon)
            .map(|w| w.reload_seconds * (1.0 - u))
            .unwrap_or(0.0),
        _ => 0.0,
    };
    if pose == Pose::SlideFire {
        sim.player.locomotion = Locomotion::Slide { time: 0.3 };
    } else if sim.is_sliding() {
        sim.player.locomotion = Locomotion::Ground;
    }
    sim.player.vel = if pose == Pose::Sprint {
        Vec3::new(yaw.sin(), 0.0, yaw.cos()) * 9.3
    } else {
        Vec3::ZERO
    };
    sim.player.grounded = true;
    if let Some(feel) = feel.as_mut() {
        feel.review_inspect = match pose {
            Pose::Inspect(u) => Some(u),
            _ => None,
        };
        if pose == Pose::SlideFire {
            feel.since_shot = 0.0;
        }
    }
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
