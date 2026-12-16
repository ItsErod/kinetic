//! Mouse look and configurable binds. Edges latch until the fixed step consumes them.

use bevy::input::mouse::AccumulatedMouseMotion;
use bevy::prelude::*;
use bevy::window::{CursorGrabMode, CursorOptions};
use kinetic_protocol::MantleMode;
use kinetic_sim::PlayerInput;

use crate::persist;
use crate::Game;

/// Stores the state of player inputs that need to be latched.
#[derive(Resource, Default)]
pub struct Latch {
    pub yaw: f32,
    pub pitch: f32,
    pub jump_pressed: bool,
    pub crouch_pressed: bool,
    pub fire_pressed: bool,
    pub reload_pressed: bool,
    pub grapple_pressed: bool,
    pub grapple_released: bool,
    pub restart: bool,
    pub weapon_slot: Option<u8>,
    pub strafe: f32,
    pub inspect_pressed: bool,
}

/// Processes mouse and keyboard inputs to update the game state.
pub fn look_and_buttons(
    mut game: ResMut<Game>,
    mut latch: ResMut<Latch>,
    keys: Res<ButtonInput<KeyCode>>,
    mouse_buttons: Res<ButtonInput<MouseButton>>,
    mouse: Res<AccumulatedMouseMotion>,
    mut cursor: Query<&mut CursorOptions>,
) {
    // Clones the keybindings from game settings.
    let binds = game.settings.keybinds.clone();
    let sens = game.settings.mouse_sensitivity;
    // Checks if the cursor is locked to process mouse input.
    if cursor
        .iter()
        .any(|cursor| cursor.grab_mode == CursorGrabMode::Locked)
    {
        latch.yaw -= mouse.delta.x * sens;
        latch.pitch = (latch.pitch - mouse.delta.y * sens).clamp(-1.52, 1.52);
    }

    if just(&keys, &mouse_buttons, &binds.jump) {
        latch.jump_pressed = true;
    }
    if just(&keys, &mouse_buttons, &binds.slide) {
        latch.crouch_pressed = true;
    }
    if just(&keys, &mouse_buttons, &binds.fire) {
        latch.fire_pressed = true;
    }
    if just(&keys, &mouse_buttons, &binds.reload) {
        latch.reload_pressed = true;
    }
    if just(&keys, &mouse_buttons, &binds.grapple) {
        latch.grapple_pressed = true;
    }
    if released(&keys, &mouse_buttons, &binds.grapple) {
        latch.grapple_released = true;
    }
    if just(&keys, &mouse_buttons, &binds.inspect) {
        latch.inspect_pressed = true;
    }
    if just(&keys, &mouse_buttons, &binds.restart) {
        latch.restart = true;
    }
    if just(&keys, &mouse_buttons, &binds.weapon_1) {
        latch.weapon_slot = Some(0);
    }
    if just(&keys, &mouse_buttons, &binds.weapon_2) {
        latch.weapon_slot = Some(1);
    }
    if just(&keys, &mouse_buttons, &binds.weapon_3) {
        latch.weapon_slot = Some(2);
    }
    if just(&keys, &mouse_buttons, &binds.weapon_4) {
        latch.weapon_slot = Some(3);
    }
    if just(&keys, &mouse_buttons, &binds.toggle_speedometer) {
        game.settings.show_speedometer = !game.settings.show_speedometer;
        persist::save_settings(&game.save_dir, &game.settings);
    }
    if just(&keys, &mouse_buttons, &binds.toggle_telemetry) {
        game.settings.show_telemetry = !game.settings.show_telemetry;
        persist::save_settings(&game.save_dir, &game.settings);
    }
    if just(&keys, &mouse_buttons, &binds.cycle_mantle) {
        game.settings.mantle_mode = match game.settings.mantle_mode {
            MantleMode::AutoVaultLowTapHigh => MantleMode::FullAuto,
            MantleMode::FullAuto => MantleMode::TapJumpOnly,
            MantleMode::TapJumpOnly => MantleMode::AutoVaultLowTapHigh,
        };
        game.sim.mantle_mode = game.settings.mantle_mode;
        persist::save_settings(&game.save_dir, &game.settings);
    }

    let left = held(&keys, &mouse_buttons, &binds.left);
    let right = held(&keys, &mouse_buttons, &binds.right);
    latch.strafe = (right as i32 - left as i32) as f32;

    if keys.just_pressed(KeyCode::Escape) {
        for mut cursor in &mut cursor {
            cursor.visible = true;
            cursor.grab_mode = CursorGrabMode::None;
        }
    }
    if mouse_buttons.just_pressed(MouseButton::Left) {
        for mut cursor in &mut cursor {
            cursor.visible = false;
            cursor.grab_mode = CursorGrabMode::Locked;
        }
    }
}

/// Simulates player input based on current state.
pub fn simulate(
    mut game: ResMut<Game>,
    mut latch: ResMut<Latch>,
    keys: Res<ButtonInput<KeyCode>>,
    mouse_buttons: Res<ButtonInput<MouseButton>>,
) {
    let binds = game.settings.keybinds.clone();
    let yaw = latch.yaw;
    let forward = Vec3::new(yaw.sin(), 0.0, yaw.cos());
    let right = forward.cross(Vec3::Y);
    let mut wish = Vec3::ZERO;
    if held(&keys, &mouse_buttons, &binds.forward) {
        wish += forward;
    }
    if held(&keys, &mouse_buttons, &binds.back) {
        wish -= forward;
    }
    if held(&keys, &mouse_buttons, &binds.right) {
        wish += right;
    }
    if held(&keys, &mouse_buttons, &binds.left) {
        wish -= right;
    }
    if wish.length_squared() > 0.01 {
        wish = wish.normalize();
    }

    let input = PlayerInput {
        wish_dir: wish,
        jump: held(&keys, &mouse_buttons, &binds.jump),
        jump_pressed: latch.jump_pressed,
        crouch: held(&keys, &mouse_buttons, &binds.slide),
        crouch_pressed: latch.crouch_pressed,
        fire: held(&keys, &mouse_buttons, &binds.fire),
        fire_pressed: latch.fire_pressed,
        aim: held(&keys, &mouse_buttons, &binds.aim),
        reload_pressed: latch.reload_pressed,
        grapple: held(&keys, &mouse_buttons, &binds.grapple),
        grapple_pressed: latch.grapple_pressed,
        grapple_released: latch.grapple_released,
        restart: latch.restart,
        yaw: latch.yaw,
        pitch: latch.pitch,
        weapon_slot: latch.weapon_slot.take(),
        walk: held(&keys, &mouse_buttons, &binds.walk),
    };
    latch.jump_pressed = false;
    latch.crouch_pressed = false;
    latch.fire_pressed = false;
    latch.reload_pressed = false;
    latch.grapple_pressed = false;
    latch.grapple_released = false;
    latch.restart = false;

    game.sim.tick(&input);
    let shots = game.sim.events.shots.clone();
    let hits = game.sim.events.hits.clone();
    let explosions = game.sim.events.explosions.clone();
    let grapple_spark = game.sim.events.grapple_spark;
    let slide_started = game.sim.events.slide_started;
    let reload_started = game.sim.events.reload_started;
    let reload_finished = game.sim.events.reload_finished;
    let new_pb = game.sim.events.new_pb;
    let ghost = if new_pb { game.sim.pb.clone() } else { None };
    let save_dir = game.save_dir.clone();
    game.fx.shots.extend(shots);
    game.fx.hits.extend(hits);
    game.fx.explosions.extend(explosions);
    game.fx.grapple_spark |= grapple_spark;
    game.fx.slide_started |= slide_started;
    game.fx.reload_started |= reload_started;
    game.fx.reload_finished |= reload_finished;
    if let Some(ghost) = ghost {
        persist::save_ghost(&save_dir, &ghost);
    }
}

/// Checks if a key or mouse button is currently held down.
fn held(keys: &ButtonInput<KeyCode>, mouse: &ButtonInput<MouseButton>, name: &str) -> bool {
    match name {
        "MouseLeft" => mouse.pressed(MouseButton::Left),
        "MouseRight" => mouse.pressed(MouseButton::Right),
        other => keycode(other).is_some_and(|code| keys.pressed(code)),
    }
}

/// Checks if a key or mouse button was just pressed.
fn just(keys: &ButtonInput<KeyCode>, mouse: &ButtonInput<MouseButton>, name: &str) -> bool {
    match name {
        "MouseLeft" => mouse.just_pressed(MouseButton::Left),
        "MouseRight" => mouse.just_pressed(MouseButton::Right),
        other => keycode(other).is_some_and(|code| keys.just_pressed(code)),
    }
}

/// Matches the input name to determine which key or button is checked.
fn released(keys: &ButtonInput<KeyCode>, mouse: &ButtonInput<MouseButton>, name: &str) -> bool {
    match name {
        "MouseLeft" => mouse.just_released(MouseButton::Left),
        "MouseRight" => mouse.just_released(MouseButton::Right),
        other => keycode(other).is_some_and(|code| keys.just_released(code)),
    }
}

fn keycode(name: &str) -> Option<KeyCode> {
    Some(match name {
        "KeyA" => KeyCode::KeyA,
        "KeyB" => KeyCode::KeyB,
        "KeyC" => KeyCode::KeyC,
        "KeyD" => KeyCode::KeyD,
        "KeyE" => KeyCode::KeyE,
        "KeyF" => KeyCode::KeyF,
        "KeyG" => KeyCode::KeyG,
        "KeyH" => KeyCode::KeyH,
        "KeyI" => KeyCode::KeyI,
        "KeyQ" => KeyCode::KeyQ,
        "KeyR" => KeyCode::KeyR,
        "KeyS" => KeyCode::KeyS,
        "KeyT" => KeyCode::KeyT,
        "KeyV" => KeyCode::KeyV,
        "KeyW" => KeyCode::KeyW,
        "KeyX" => KeyCode::KeyX,
        "KeyY" => KeyCode::KeyY,
        "KeyZ" => KeyCode::KeyZ,
        "Space" => KeyCode::Space,
        "ControlLeft" => KeyCode::ControlLeft,
        "ShiftLeft" => KeyCode::ShiftLeft,
        "AltLeft" => KeyCode::AltLeft,
        "Digit1" => KeyCode::Digit1,
        "Digit2" => KeyCode::Digit2,
        "Digit3" => KeyCode::Digit3,
        "Digit4" => KeyCode::Digit4,
        "F3" => KeyCode::F3,
        "F6" => KeyCode::F6,
        _ => return None,
    })
}
#[cfg(test)]
mod look_tests {
    use bevy::prelude::*;

    #[test]
    fn strafe_right_matches_camera_right() {
        for yaw in [0.0_f32, 0.7, 2.0, -1.3] {
            let forward = Vec3::new(yaw.sin(), 0.0, yaw.cos());
            let right = forward.cross(Vec3::Y);
            let camera = Transform::IDENTITY.looking_to(forward, Vec3::Y);
            assert!(right.dot(*camera.right()) > 0.99);
        }
    }
}
