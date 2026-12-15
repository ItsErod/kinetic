use kinetic_playtest::runner::{new_sim, run};
use kinetic_playtest::script::{expand, parse_script};

fn outcome(json: &str) -> kinetic_playtest::outcome::Outcome {
    let script = parse_script(json).unwrap();
    let mut sim = new_sim();
    run(&mut sim, &script.name, &expand(&script))
}

#[test]
fn idle_run_counts_ticks_and_seconds() {
    let o = outcome(r#"{"name":"idle","steps":[{"do":"wait","for":1}]}"#);
    assert_eq!(o.name, "idle");
    assert_eq!(o.ticks, 128);
    assert!((o.seconds - 1.0).abs() < 1e-4);
    assert!(o.distance < 1.0);
    assert!(o.final_pos.iter().all(|c| c.is_finite()));
    assert!(o.marks.is_empty());
    assert!(!o.gauntlet_finished);
    assert!(!o.locomotion_seen.is_empty());
}

#[test]
fn walking_forward_covers_ground_and_gains_speed() {
    let o = outcome(r#"{"name":"walk","steps":[{"do":"wait","for":0.5},{"do":"hold","actions":["move_forward"],"for":2}]}"#);
    assert!(o.distance > 3.0, "distance {}", o.distance);
    assert!(o.max_speed > 4.0, "max_speed {}", o.max_speed);
}

#[test]
fn tapping_jump_raises_max_height() {
    let idle = outcome(r#"{"steps":[{"do":"wait","for":1.5}]}"#);
    let jump = outcome(r#"{"steps":[{"do":"wait","for":0.5},{"do":"tap","action":"jump"},{"do":"wait","for":1}]}"#);
    assert!(jump.max_height > idle.max_height + 0.5, "{} vs {}", jump.max_height, idle.max_height);
    assert!(jump.locomotion_seen.iter().any(|l| !l.is_empty()));
    assert!(jump.locomotion_seen.len() >= 2, "{:?}", jump.locomotion_seen);
}

#[test]
fn marks_record_state_before_their_tick() {
    let o = outcome(r#"{"steps":[{"do":"mark","name":"start"},{"do":"wait","for":0.5},{"do":"hold","actions":["move_forward"],"for":1},{"do":"mark","name":"end"}]}"#);
    assert_eq!(o.marks.len(), 2);
    assert_eq!(o.marks[0].name, "start");
    assert_eq!(o.marks[0].tick, 0);
    assert_eq!(o.marks[1].name, "end");
    assert_eq!(o.marks[1].tick, 64 + 128);
    assert_eq!(o.ticks, 64 + 128 + 1);
    assert!(o.marks[1].speed > 1.0);
}

#[test]
fn runs_are_deterministic() {
    let json = r#"{"steps":[{"do":"hold","actions":["move_forward","jump"],"for":1.5},{"do":"hold","actions":["crouch"],"for":0.5}]}"#;
    assert_eq!(outcome(json), outcome(json));
}

#[test]
fn json_has_the_documented_keys() {
    let o = outcome(r#"{"name":"j","steps":[{"do":"mark","name":"m"},{"do":"wait","for":0.1}]}"#);
    let v: serde_json::Value = serde_json::from_str(&o.to_json()).unwrap();
    for k in ["name", "ticks", "seconds", "final_pos", "max_speed", "max_height", "distance", "locomotion_seen", "marks", "gauntlet_finished", "gauntlet_time"] {
        assert!(v.get(k).is_some(), "missing key {k}");
    }
    assert_eq!(v["name"], "j");
    assert_eq!(v["final_pos"].as_array().unwrap().len(), 3);
    let m = &v["marks"][0];
    assert_eq!(m["name"], "m");
    assert_eq!(m["tick"], 0);
    assert_eq!(m["pos"].as_array().unwrap().len(), 3);
    assert!(m.get("speed").is_some());
}
