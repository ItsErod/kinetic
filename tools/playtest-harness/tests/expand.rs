use glam::Vec3;
use kinetic_playtest::script::{expand, parse_script, TAP_TICKS};

fn ticks(json: &str) -> Vec<kinetic_playtest::script::TickInput> {
    expand(&parse_script(json).unwrap())
}

#[test]
fn wait_makes_idle_ticks() {
    let t = ticks(r#"{"steps":[{"do":"wait","for":1}]}"#);
    assert_eq!(t.len(), 128);
    assert!(t.iter().all(|x| x.input.wish_dir == Vec3::ZERO && !x.input.jump && !x.input.fire));
    assert!(t.iter().all(|x| x.marks.is_empty()));
}

#[test]
fn hold_forward_then_release() {
    let t = ticks(r#"{"steps":[{"do":"hold","actions":["move_forward"],"for":0.5},{"do":"wait","for":0.25}]}"#);
    assert_eq!(t.len(), 64 + 32);
    assert!(t[..64].iter().all(|x| x.input.wish_dir == Vec3::Z));
    assert!(t[64..].iter().all(|x| x.input.wish_dir == Vec3::ZERO));
}

#[test]
fn hold_with_release_false_keeps_the_action() {
    let t = ticks(r#"{"steps":[{"do":"hold","actions":["move_forward"],"for":0.25,"release":false},{"do":"wait","for":0.25},{"do":"release_all"},{"do":"wait","for":0.25}]}"#);
    assert_eq!(t.len(), 96);
    assert!(t[..64].iter().all(|x| x.input.wish_dir == Vec3::Z));
    assert!(t[64..].iter().all(|x| x.input.wish_dir == Vec3::ZERO));
}

#[test]
fn movement_directions_and_diagonals_are_normalized() {
    let back = ticks(r#"{"steps":[{"do":"hold","actions":["move_back"],"for":0.02}]}"#);
    assert_eq!(back[0].input.wish_dir, -Vec3::Z);
    let left = ticks(r#"{"steps":[{"do":"hold","actions":["move_left"],"for":0.02}]}"#);
    assert_eq!(left[0].input.wish_dir, -Vec3::X);
    let right = ticks(r#"{"steps":[{"do":"hold","actions":["move_right"],"for":0.02}]}"#);
    assert_eq!(right[0].input.wish_dir, Vec3::X);
    let diag = ticks(r#"{"steps":[{"do":"hold","actions":["move_forward","move_right"],"for":0.02}]}"#);
    assert!((diag[0].input.wish_dir.length() - 1.0).abs() < 1e-5);
    assert!(diag[0].input.wish_dir.x > 0.0 && diag[0].input.wish_dir.z > 0.0);
    let cancel = ticks(r#"{"steps":[{"do":"hold","actions":["move_forward","move_back"],"for":0.02}]}"#);
    assert_eq!(cancel[0].input.wish_dir, Vec3::ZERO);
}

#[test]
fn jump_hold_has_a_pressed_edge_on_the_first_tick_only() {
    let t = ticks(r#"{"steps":[{"do":"hold","actions":["jump"],"for":0.1}]}"#);
    assert!(t.len() > 3);
    assert!(t.iter().all(|x| x.input.jump));
    assert!(t[0].input.jump_pressed);
    assert!(t[1..].iter().all(|x| !x.input.jump_pressed));
}

#[test]
fn tap_lasts_tap_ticks_with_one_edge() {
    let t = ticks(r#"{"steps":[{"do":"tap","action":"jump"},{"do":"wait","for":0.1}]}"#);
    assert_eq!(TAP_TICKS, 4);
    assert!(t[..TAP_TICKS].iter().all(|x| x.input.jump));
    assert!(t[0].input.jump_pressed);
    assert!(t[1..TAP_TICKS].iter().all(|x| !x.input.jump_pressed));
    assert!(t[TAP_TICKS..].iter().all(|x| !x.input.jump && !x.input.jump_pressed));
}

#[test]
fn other_actions_map_to_input_fields() {
    let t = ticks(r#"{"steps":[{"do":"hold","actions":["crouch","fire","aim","walk","grapple"],"for":0.03},{"do":"tap","action":"reload"},{"do":"wait","for":0.02}]}"#);
    let first = &t[0].input;
    assert!(first.crouch && first.crouch_pressed);
    assert!(first.fire && first.fire_pressed);
    assert!(first.aim && first.walk);
    assert!(first.grapple && first.grapple_pressed);
    assert!(!t[1].input.crouch_pressed && !t[1].input.fire_pressed && !t[1].input.grapple_pressed);
    let after_hold = t.iter().position(|x| x.input.reload_pressed).unwrap();
    assert!(!t[after_hold].input.crouch && !t[after_hold].input.fire);
    assert!(t[after_hold].input.grapple_released);
    assert_eq!(t.iter().filter(|x| x.input.reload_pressed).count(), 1);
}

#[test]
fn yaw_and_pitch_persist_in_radians() {
    let t = ticks(r#"{"steps":[{"do":"yaw","deg":90},{"do":"pitch","deg":-30},{"do":"wait","for":0.05},{"do":"yaw","deg":0},{"do":"wait","for":0.05}]}"#);
    assert!((t[0].input.yaw - std::f32::consts::FRAC_PI_2).abs() < 1e-5);
    assert!((t[0].input.pitch + 30f32.to_radians()).abs() < 1e-5);
    let last = t.last().unwrap();
    assert!(last.input.yaw.abs() < 1e-6);
    assert!((last.input.pitch + 30f32.to_radians()).abs() < 1e-5);
}

#[test]
fn marks_attach_to_the_next_tick_and_trailing_marks_get_an_extra_tick() {
    let t = ticks(r#"{"steps":[{"do":"mark","name":"a"},{"do":"mark","name":"b"},{"do":"wait","for":0.02},{"do":"mark","name":"end"}]}"#);
    assert_eq!(t.len(), 3 + 1);
    assert_eq!(t[0].marks, vec!["a".to_string(), "b".to_string()]);
    assert!(t[1].marks.is_empty() && t[2].marks.is_empty());
    assert_eq!(t[3].marks, vec!["end".to_string()]);
}

#[test]
fn skipped_steps_and_unknown_actions_take_no_time_and_do_nothing() {
    let t = ticks(r#"{"steps":[{"do":"shot","name":"x"},{"do":"hold","actions":["tablet"],"for":0.02},{"do":"warp","pos":[0,0,0]}]}"#);
    assert_eq!(t.len(), 3);
    assert!(t.iter().all(|x| x.input.wish_dir == Vec3::ZERO && !x.input.jump && !x.input.fire));
}
