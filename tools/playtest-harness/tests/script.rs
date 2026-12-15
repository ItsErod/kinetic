use kinetic_playtest::script::{parse_script, seconds_to_ticks, Step};

#[test]
fn parses_every_supported_step() {
    let s = parse_script(
        r#"{"name":"t","steps":[
        {"do":"wait","for":1.5},
        {"do":"hold","actions":["move_forward","jump"],"for":2,"release":false},
        {"do":"hold","actions":["crouch"],"for":1},
        {"do":"tap","action":"reload"},
        {"do":"yaw","deg":90},
        {"do":"pitch","deg":-10},
        {"do":"release_all"},
        {"do":"mark","name":"here"},
        {"do":"shot","name":"x"},
        {"do":"warp","pos":[0,0,0]}
        ]}"#,
    )
    .unwrap();
    assert_eq!(s.name, "t");
    assert_eq!(s.steps.len(), 10);
    assert_eq!(s.steps[0], Step::Wait { seconds: 1.5 });
    assert_eq!(
        s.steps[1],
        Step::Hold { actions: vec!["move_forward".into(), "jump".into()], seconds: 2.0, release: false }
    );
    assert_eq!(s.steps[2], Step::Hold { actions: vec!["crouch".into()], seconds: 1.0, release: true });
    assert_eq!(s.steps[3], Step::Tap { action: "reload".into() });
    assert_eq!(s.steps[4], Step::Yaw { degrees: 90.0 });
    assert_eq!(s.steps[5], Step::Pitch { degrees: -10.0 });
    assert_eq!(s.steps[6], Step::ReleaseAll);
    assert_eq!(s.steps[7], Step::Mark { name: "here".into() });
    assert_eq!(s.steps[8], Step::Skipped { kind: "shot".into() });
    assert_eq!(s.steps[9], Step::Skipped { kind: "warp".into() });
}

#[test]
fn name_defaults_to_unnamed() {
    assert_eq!(parse_script(r#"{"steps":[]}"#).unwrap().name, "unnamed");
}

#[test]
fn the_real_replay_file_parses() {
    let text = include_str!("fixtures/walk.json");
    let s = parse_script(text).unwrap();
    assert_eq!(s.name, "walk-and-jump");
    assert_eq!(s.steps.len(), 8);
}

#[test]
fn errors_are_exact() {
    assert!(parse_script("{oops").unwrap_err().starts_with("invalid json: "));
    assert_eq!(parse_script("{}").unwrap_err(), "script has no steps array");
    assert_eq!(parse_script(r#"{"steps":[{"for":1}]}"#).unwrap_err(), "step 1 has no do");
    assert_eq!(parse_script(r#"{"steps":[{"do":"wait"}]}"#).unwrap_err(), "step 1: wait needs a number for");
    assert_eq!(
        parse_script(r#"{"steps":[{"do":"wait","for":1},{"do":"hold","for":1}]}"#).unwrap_err(),
        "step 2: hold needs actions and a number for"
    );
    assert_eq!(parse_script(r#"{"steps":[{"do":"tap"}]}"#).unwrap_err(), "step 1: tap needs an action");
    assert_eq!(parse_script(r#"{"steps":[{"do":"yaw"}]}"#).unwrap_err(), "step 1: yaw needs a number deg");
    assert_eq!(parse_script(r#"{"steps":[{"do":"pitch","deg":"x"}]}"#).unwrap_err(), "step 1: pitch needs a number deg");
    assert_eq!(parse_script(r#"{"steps":[{"do":"mark"}]}"#).unwrap_err(), "step 1: mark needs a name");
    assert_eq!(parse_script(r#"{"steps":[{"do":"dance"}]}"#).unwrap_err(), "step 1: unknown step 'dance'");
}

#[test]
fn seconds_convert_at_128_ticks_per_second() {
    assert_eq!(seconds_to_ticks(1.0), 128);
    assert_eq!(seconds_to_ticks(0.5), 64);
    assert_eq!(seconds_to_ticks(0.0), 0);
    assert_eq!(seconds_to_ticks(-3.0), 0);
}
