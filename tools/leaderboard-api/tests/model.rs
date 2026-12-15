use kinetic_lb::model::{clamp_limit, validate, RunSubmission};

fn run(name: &str, map: &str, time_ms: i64, team: &str) -> RunSubmission {
    RunSubmission {
        player_name: name.to_string(),
        map_id: map.to_string(),
        time_ms,
        team: team.to_string(),
        client: "kinetic-godot".to_string(),
    }
}

#[test]
fn good_run_is_kept() {
    let ok = validate(&run("Kestrel-Six", "hub_parkour", 41250, "red")).unwrap();
    assert_eq!(ok.player_name, "Kestrel-Six");
    assert_eq!(ok.map_id, "hub_parkour");
    assert_eq!(ok.time_ms, 41250);
    assert_eq!(ok.team, "red");
}

#[test]
fn name_is_trimmed_and_cut_to_24_chars() {
    let ok = validate(&run("  Rook  ", "range", 1000, "")).unwrap();
    assert_eq!(ok.player_name, "Rook");
    let long = "abcdefghijklmnopqrstuvwxyz0123456789";
    let ok = validate(&run(long, "range", 1000, "")).unwrap();
    assert_eq!(ok.player_name.chars().count(), 24);
    assert!(long.starts_with(&ok.player_name));
}

#[test]
fn empty_fields_are_rejected_with_messages() {
    assert_eq!(validate(&run("   ", "range", 1000, "")).unwrap_err(), "player_name is empty");
    assert_eq!(validate(&run("Rook", "  ", 1000, "")).unwrap_err(), "map_id is empty");
}

#[test]
fn time_must_be_positive_and_under_an_hour() {
    assert_eq!(validate(&run("Rook", "range", 0, "")).unwrap_err(), "time_ms must be positive");
    assert_eq!(validate(&run("Rook", "range", -5, "")).unwrap_err(), "time_ms must be positive");
    assert_eq!(validate(&run("Rook", "range", 3_600_001, "")).unwrap_err(), "time_ms is too large");
    assert!(validate(&run("Rook", "range", 3_600_000, "")).is_ok());
}

#[test]
fn team_is_empty_red_or_blue_any_case() {
    assert_eq!(validate(&run("Rook", "range", 1000, "BLUE")).unwrap().team, "blue");
    assert_eq!(validate(&run("Rook", "range", 1000, " Red ")).unwrap().team, "red");
    assert_eq!(validate(&run("Rook", "range", 1000, "")).unwrap().team, "");
    assert_eq!(validate(&run("Rook", "range", 1000, "green")).unwrap_err(), "team must be red or blue");
}

#[test]
fn limit_defaults_to_10_and_clamps_to_1_to_100() {
    assert_eq!(clamp_limit(None), 10);
    assert_eq!(clamp_limit(Some(25)), 25);
    assert_eq!(clamp_limit(Some(0)), 1);
    assert_eq!(clamp_limit(Some(-4)), 1);
    assert_eq!(clamp_limit(Some(100)), 100);
    assert_eq!(clamp_limit(Some(5000)), 100);
}
