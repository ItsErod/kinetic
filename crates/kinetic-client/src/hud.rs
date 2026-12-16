//! Minimal HUD: crosshair, split timer, speedometer, diegetic backup is on the gun.
//! F3 opens the telemetry strip.

use bevy::prelude::*;
use kinetic_protocol::MantleMode;

use crate::Game;

/// Represents the timer text component.
#[derive(Component)]
pub(crate) struct TimerText;
#[derive(Component)]
pub(crate) struct DeltaText;
#[derive(Component)]
pub(crate) struct SpeedText;
/// Represents the speed text component.
#[derive(Component)]
pub(crate) struct SpeedFill;
#[derive(Component)]
pub(crate) struct TelemetryText;
#[derive(Component)]
pub(crate) struct HintText;
/// Represents the telemetry text component.
#[derive(Component)]
pub(crate) struct DpsText;
#[derive(Component)]
pub(crate) struct HitText;
#[derive(Component)]
pub(crate) struct Flash;

#[derive(Resource, Default)]
pub(crate) struct HudPulse {
    hit: f32,
    head: bool,
    flash: f32,
    dps: Vec<(f32, f32)>,
    clock: f32,
    fps: f32,
}

/// Spawns all necessary HUD entities and components.
pub fn spawn(mut commands: Commands) {
    commands.init_resource::<HudPulse>();
    commands.spawn((
        TimerText,
        Text::new("00:00.00"),
        TextFont::from_font_size(FontSize::Px(28.0)),
        TextColor(Color::srgb(0.9, 0.96, 1.0)),
        Node {
            position_type: PositionType::Absolute,
            top: px(18.0),
            left: px(0.0),
            right: px(0.0),
            justify_content: JustifyContent::Center,
            ..default()
        },
    ));
    commands.spawn((
        DeltaText,
        Text::new(""),
        TextFont::from_font_size(FontSize::Px(20.0)),
        TextColor(Color::srgb(0.7, 0.9, 0.75)),
        Node {
            position_type: PositionType::Absolute,
            top: px(24.0),
            left: Val::Percent(50.0),
            margin: UiRect {
                left: px(56.0),
                ..default()
            },
            ..default()
        },
    ));
    commands.spawn((
        SpeedText,
        Text::new("0.0 m/s"),
        TextFont::from_font_size(FontSize::Px(16.0)),
        TextColor(Color::srgb(0.8, 0.9, 0.95)),
        Node {
            position_type: PositionType::Absolute,
            bottom: px(28.0),
            left: Val::Percent(50.0),
            margin: UiRect {
                left: px(-28.0),
                ..default()
            },
            ..default()
        },
    ));
    commands
        .spawn((
            Node {
                position_type: PositionType::Absolute,
                bottom: px(18.0),
                left: Val::Percent(50.0),
                margin: UiRect {
                    left: px(-80.0),
                    ..default()
                },
                width: px(160.0),
                height: px(4.0),
                ..default()
            },
            BackgroundColor(Color::srgba(1.0, 1.0, 1.0, 0.15)),
        ))
        .with_children(|parent| {
            parent.spawn((
                SpeedFill,
                Node {
                    width: px(0.0),
                    height: px(4.0),
                    ..default()
                },
                BackgroundColor(Color::srgb(0.4, 0.95, 1.0)),
            ));
        });
    spawn_bar(&mut commands, px(-18.0), px(-1.0), px(10.0), px(2.0));
    spawn_bar(&mut commands, px(8.0), px(-1.0), px(10.0), px(2.0));
    spawn_bar(&mut commands, px(-1.0), px(-18.0), px(2.0), px(10.0));
    spawn_bar(&mut commands, px(-1.0), px(8.0), px(2.0), px(10.0));
    commands.spawn((
        HitText,
        Text::new(""),
        TextFont::from_font_size(FontSize::Px(22.0)),
        TextColor(Color::WHITE),
        Node {
            position_type: PositionType::Absolute,
            left: Val::Percent(50.0),
            top: Val::Percent(50.0),
            margin: UiRect {
                left: px(-8.0),
                top: px(-28.0),
                ..default()
            },
            ..default()
        },
    ));
    commands.spawn((
        Flash,
        Node {
            position_type: PositionType::Absolute,
            width: Val::Percent(100.0),
            height: Val::Percent(100.0),
            ..default()
        },
        BackgroundColor(Color::srgba(1.0, 1.0, 1.0, 0.0)),
        GlobalZIndex(-1),
    ));
    commands.spawn((
        TelemetryText,
        Text::new(""),
        TextFont::from_font_size(FontSize::Px(14.0)),
        TextColor(Color::srgb(0.75, 0.95, 0.85)),
        Node {
            position_type: PositionType::Absolute,
            top: px(12.0),
            left: px(12.0),
            ..default()
        },
    ));
    commands.spawn((
        HintText,
        Text::new("WASD move   SPACE jump   CTRL slide   F grapple   LMB fire   RMB aim   Q reload   T inspect   R restart   V speed   F3 telemetry"),
        TextFont::from_font_size(FontSize::Px(14.0)),
        TextColor(Color::srgba(0.9, 0.95, 1.0, 0.8)),
        Node {
            position_type: PositionType::Absolute,
            bottom: px(48.0),
            left: px(16.0),
            ..default()
        },
    ));
    commands.spawn((
        DpsText,
        Text::new(""),
        TextFont::from_font_size(FontSize::Px(18.0)),
        TextColor(Color::srgb(1.0, 0.78, 0.35)),
        Node {
            position_type: PositionType::Absolute,
            top: px(64.0),
            left: px(16.0),
            ..default()
        },
    ));
}

/// Spawns a bar UI element at specified positions.
fn spawn_bar(commands: &mut Commands, left: Val, top: Val, width: Val, height: Val) {
    commands.spawn((
        Node {
            position_type: PositionType::Absolute,
            left: Val::Percent(50.0),
            top: Val::Percent(50.0),
            margin: UiRect {
                left,
                top,
                ..default()
            },
            width,
            height,
            ..default()
        },
        BackgroundColor(Color::srgba(0.85, 0.95, 1.0, 0.9)),
    ));
}

/// Updates and draws all HUD elements based on game state.
pub(crate) fn draw(
    game: Res<Game>,
    time: Res<Time>,
    mut pulse: ResMut<HudPulse>,
    mut timer: Query<&mut Text, With<TimerText>>,
    mut delta: Query<(&mut Text, &mut TextColor), (With<DeltaText>, Without<TimerText>)>,
    mut speed: Query<&mut Text, (With<SpeedText>, Without<TimerText>, Without<DeltaText>)>,
    mut fill: Query<&mut Node, With<SpeedFill>>,
    mut telemetry: Query<
        &mut Text,
        (
            With<TelemetryText>,
            Without<TimerText>,
            Without<DeltaText>,
            Without<SpeedText>,
        ),
    >,
    mut hint: Query<
        &mut Text,
        (
            With<HintText>,
            Without<TelemetryText>,
            Without<TimerText>,
            Without<DeltaText>,
            Without<SpeedText>,
        ),
    >,
    mut dps_text: Query<
        &mut Text,
        (
            With<DpsText>,
            Without<HintText>,
            Without<TelemetryText>,
            Without<TimerText>,
            Without<DeltaText>,
            Without<SpeedText>,
        ),
    >,
    mut hit_text: Query<
        (&mut Text, &mut TextColor),
        (
            With<HitText>,
            Without<TimerText>,
            Without<DeltaText>,
            Without<SpeedText>,
            Without<TelemetryText>,
            Without<HintText>,
            Without<DpsText>,
        ),
    >,
    mut flash: Query<&mut BackgroundColor, With<Flash>>,
) {
    let dt = time.delta_secs();
    pulse.clock += dt;
    // Calculates frames per second based on time delta.
    let instant = 1.0 / dt.max(0.0001);
    pulse.fps = pulse.fps * 0.9 + instant * 0.1;
    for hit in &game.fx.hits {
        pulse.hit = 0.12;
        pulse.head = hit.head;
        if hit.killed {
            pulse.flash = 0.08;
        }
        if game
            .sim
            .world
            .targets
            .get(hit.target)
            .is_some_and(|target| target.id.starts_with("range_"))
        {
            let clock = pulse.clock;
            pulse.dps.push((clock, hit.damage));
        }
    }
    pulse.hit = (pulse.hit - dt).max(0.0);
    pulse.flash = (pulse.flash - dt).max(0.0);
    let clock = pulse.clock;
    pulse.dps.retain(|(stamp, _)| clock - stamp < 1.0);

    let sim = &game.sim;
    let shown = if sim.gauntlet.finished {
        sim.gauntlet.final_time
    } else {
        sim.gauntlet.time
    };
    if let Ok(mut text) = timer.single_mut() {
        // Updates timer text based on game state.
        if sim.gauntlet.active || sim.gauntlet.finished {
            *text = Text::new(format_time(shown));
        } else {
            *text = Text::new(zone_banner(sim.player.pos));
        }
    }
    // Updates text and color for live delta value display.
    if let Ok((mut text, mut color)) = delta.single_mut() {
        // Begins updating delta text based on live delta value.
        if let Some(value) = sim.live_delta() {
            // Checks if the delta value is negative or positive to format text accordingly.
            if value <= 0.0 {
                *text = Text::new(format!("-{:.2}", -value));
                color.0 = Color::srgb(0.45, 1.0, 0.62);
            } else {
                *text = Text::new(format!("+{value:.2}"));
                color.0 = Color::srgb(1.0, 0.42, 0.34);
            }
        } else {
            *text = Text::new("");
        }
    }

    // Retrieves horizontal speed from simulation.
    let speed_value = sim.horizontal_speed();
    if let Ok(mut text) = speed.single_mut() {
        *text = Text::new(if game.settings.show_speedometer {
            format!("{speed_value:.1} m/s")
        } else {
            String::new()
        });
    }
    if let Ok(mut node) = fill.single_mut() {
        let width = if game.settings.show_speedometer {
            (speed_value / 30.0).clamp(0.0, 1.0) * 160.0
        } else {
            0.0
        };
        node.width = px(width);
    }

    // Updates telemetry text based on game settings and simulation data.
    if let Ok(mut text) = telemetry.single_mut() {
        if game.settings.show_telemetry {
            let mode = match game.settings.mantle_mode {
                MantleMode::AutoVaultLowTapHigh => "auto low / tap high",
                MantleMode::FullAuto => "full auto mantle",
                MantleMode::TapJumpOnly => "tap jump only",
            };
            // Maps active weapon index to its display name.
            let weapon = sim
                .weapons
                .get(sim.active)
                .map(|w| w.display_name.as_str())
                .unwrap_or("-");
            // Retrieves gun details from simulation.
            let gun = sim.guns.get(sim.active);
            let mag = gun.map(|g| g.mag).unwrap_or(0);
            let reserve = gun.map(|g| g.reserve).unwrap_or(0);
            *text = Text::new(format!(
                "FPS {fps:.0}   frame {ms:.2} ms\nstate {state}   grounded {ground}\nspeed {speed:.2}   tick {tick}\npos {x:.1} {y:.1} {z:.1}\n{weapon}  {mag}/{reserve}   spread {spread:.2} deg\nmantle: {mode}\nPB {pb}",
                fps = pulse.fps,
                ms = 1000.0 / pulse.fps.max(1.0),
                state = sim.player.locomotion.label(),
                ground = if sim.player.grounded { "yes" } else { "no" },
                speed = speed_value,
                tick = sim.tick,
                x = sim.player.pos.x,
                y = sim.player.pos.y,
                z = sim.player.pos.z,
                spread = sim.spread_degrees(),
                pb = sim.pb.as_ref().map(|pb| format_time(pb.final_time)).unwrap_or_else(|| "none".into()),
            ));
        } else {
            *text = Text::new("");
        }
    }

    // Updates hint text based on player position and gauntlet status.
    if let Ok(mut text) = hint.single_mut() {
        let near = station_hint(sim.player.pos);
        if sim.gauntlet.active {
            *text = Text::new("");
        } else if let Some(label) = near {
            *text = Text::new(label);
        } else {
            *text = Text::new("WASD move   SPACE jump   CTRL slide   F grapple   LMB fire   RMB aim   Q reload   T inspect   R restart   V speed   F3 telemetry");
        }
    }
    if let Ok(mut text) = dps_text.single_mut() {
        // Checks if player is within firing range.
        let in_range = sim.player.pos.x < -8.0 && sim.player.pos.z < -6.0;
        if in_range {
            let total: f32 = pulse.dps.iter().map(|(_, damage)| damage).sum();
            *text = Text::new(format!("RANGE DPS {total:.0}"));
        } else {
            *text = Text::new("");
        }
    }
    if let Ok((mut text, mut color)) = hit_text.single_mut() {
        if pulse.hit > 0.0 {
            if pulse.head {
                *text = Text::new("X");
                color.0 = Color::srgb(1.0, 0.82, 0.35);
            } else {
                *text = Text::new("+");
                color.0 = Color::WHITE;
            }
        } else {
            *text = Text::new("");
        }
    }
    if let Ok(mut color) = flash.single_mut() {
        let alpha = (pulse.flash / 0.08).clamp(0.0, 1.0) * 0.45;
        color.0 = Color::srgba(1.0, 1.0, 1.0, alpha);
    }
}

/// Formats time in minutes and seconds.
fn format_time(seconds: f32) -> String {
    let seconds = seconds.max(0.0);
    let mins = (seconds / 60.0) as u32;
    let rest = seconds - mins as f32 * 60.0;
    format!("{mins:02}:{rest:05.2}")
}

/// Top banner zone name, driven by the player position.
fn zone_banner(pos: Vec3) -> &'static str {
    if pos.z >= 300.0 {
        "FINISH"
    } else if pos.z >= 265.0 {
        "VAULT"
    } else if pos.z >= 215.0 {
        "GRAPPLE"
    } else if pos.z >= 145.0 {
        "SLIDE"
    } else if pos.z >= 60.0 {
        "CANYON / WALL RUN"
    } else if pos.z >= 28.0 {
        "GAUNTLET"
    } else if pos.x < -8.0 && pos.z < -6.0 {
        "FIRING RANGE"
    } else if pos.x > 12.0 && pos.z < 14.0 && pos.z > -8.0 {
        "PARKOUR BAY"
    } else {
        "HUB"
    }
}
/// Provides station hint based on player position.
fn station_hint(pos: Vec3) -> Option<&'static str> {
    if pos.x > 4.0 && pos.x < 8.5 && pos.z > 6.0 && pos.z < 11.0 {
        Some("GUNSMITH WORKBENCH  //  nanobot assembly lands in v0.2.0")
    } else if pos.x > 7.8 && pos.x < 10.5 && pos.z > 6.0 && pos.z < 11.0 {
        Some("ARMOR LOCKER  //  loadouts land in v0.2.0")
    } else if pos.z < -20.0 && pos.x.abs() < 8.0 {
        Some("ONLINE LEADERBOARD  //  api.kinetic.erod.dev lands in v0.2.0")
    } else if pos.x < -8.0 && pos.z < -6.0 {
        Some("FIRING RANGE  //  recoil wall and a rolling 1s DPS readout")
    } else if pos.x > 12.0 && pos.z < 14.0 && pos.z > -8.0 {
        Some("PARKOUR BAY  //  wall run, mantle, grapple")
    } else {
        None
    }
}
