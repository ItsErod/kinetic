use kinetic_playtest::outcome::{MarkRecord, Outcome};

#[test]
fn to_json_has_every_key_with_the_right_values() {
    let o = Outcome {
        name: "demo".to_string(),
        ticks: 256,
        seconds: 2.0,
        final_pos: [1.0, 2.0, 3.0],
        max_speed: 9.5,
        max_height: 4.25,
        distance: 18.0,
        locomotion_seen: vec!["Ground".to_string(), "Air".to_string()],
        marks: vec![MarkRecord { name: "m".to_string(), tick: 7, pos: [0.5, 0.0, -1.5], speed: 3.0 }],
        gauntlet_finished: true,
        gauntlet_time: 41.5,
    };
    let text = o.to_json();
    assert!(text.contains('\n'), "must be pretty printed");
    let v: serde_json::Value = serde_json::from_str(&text).unwrap();
    assert_eq!(v["name"], "demo");
    assert_eq!(v["ticks"], 256);
    assert_eq!(v["seconds"], 2.0);
    assert_eq!(v["final_pos"], serde_json::json!([1.0, 2.0, 3.0]));
    assert_eq!(v["max_speed"], 9.5);
    assert_eq!(v["max_height"], 4.25);
    assert_eq!(v["distance"], 18.0);
    assert_eq!(v["locomotion_seen"], serde_json::json!(["Ground", "Air"]));
    assert_eq!(v["marks"][0]["name"], "m");
    assert_eq!(v["marks"][0]["tick"], 7);
    assert_eq!(v["marks"][0]["pos"], serde_json::json!([0.5, 0.0, -1.5]));
    assert_eq!(v["marks"][0]["speed"], 3.0);
    assert_eq!(v["gauntlet_finished"], true);
    assert_eq!(v["gauntlet_time"], 41.5);
}
