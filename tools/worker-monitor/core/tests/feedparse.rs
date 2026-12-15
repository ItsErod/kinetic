use serde_json::json;
use wm_core::feedparse::machines_from_feed;

#[test]
fn feed_maps_workers_to_machines() {
    let feed = json!({
        "workers": [
            {"machine": "M1 Pro", "worker": "Godot worker", "state": "running", "current_job": "G1 Fix the thing", "started_at": "2026-12-15 09:00:00", "log_tail": ["a", "b", "c"]},
            {"machine": "Gaming PC", "worker": "Claude", "state": "stopped", "current_job": "", "log_tail": []}
        ],
        "jobs": [
            {"status": "queued", "owner": "M1 Pro worker"},
            {"status": "queued", "owner": "M1 Pro worker"},
            {"status": "done", "owner": "M1 Pro worker"}
        ]
    });
    let ms = machines_from_feed(Some(&feed));
    let ids: Vec<&str> = ms.iter().map(|m| m.id.as_str()).collect();
    assert_eq!(ids, vec!["pc", "m1", "m5", "xeon"]);
    assert_eq!(ms[0].state, "paused");
    assert_eq!(ms[1].name, "M1 Pro");
    assert_eq!(ms[1].state, "busy");
    assert_eq!(ms[1].queued, 2);
    assert_eq!(ms[1].current.as_ref().unwrap().id, "G1");
    assert_eq!(ms[1].current.as_ref().unwrap().title, "Fix the thing");
    assert_eq!(ms[1].log_tail, vec!["a", "b", "c"]);
    assert_eq!(ms[2].state, "offline");
    assert_eq!(ms[2].state_reason, "not in the status feed yet");
}

#[test]
fn missing_feed_means_all_offline() {
    let ms = machines_from_feed(None);
    assert_eq!(ms.len(), 4);
    assert!(ms.iter().all(|m| m.state == "offline" && m.state_reason == "dashboard feed unreachable"));
}
