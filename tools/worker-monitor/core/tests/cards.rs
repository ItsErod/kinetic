use std::fs;
use wm_core::cards::{card_from, is_failing, scan_queue, QueueStats};
use wm_core::model::{Job, Machine};

fn tmp(name: &str) -> std::path::PathBuf {
    let d = std::env::temp_dir().join(format!("wm-cards-{}-{}", name, std::process::id()));
    let _ = fs::remove_dir_all(&d);
    fs::create_dir_all(&d).unwrap();
    d
}

fn job(dir: &std::path::Path, id: &str, status: &str, finished: &str, result: &str) {
    let text = format!("id: {}\nstatus: {}\nfinished_at: {}\nresult: {}\n---\nbody\n", id, status, finished, result);
    fs::write(dir.join(format!("{}.md", id)), text).unwrap();
}

#[test]
fn scan_counts_done_today_and_finds_the_latest() {
    let d = tmp("scan");
    job(&d, "A1", "done", "2026-12-15 09:00:00", "commit aaa");
    job(&d, "A2", "done-manual", "2026-12-15 11:30:00", "commit bbb");
    job(&d, "A3", "done", "2026-12-14 23:59:59", "commit old");
    job(&d, "A4", "open", "", "");
    job(&d, "A5", "failed", "2026-12-15 12:00:00", "failed: x");
    let s = scan_queue(&d, "2026-12-15");
    assert_eq!(s.done_today, 2);
    assert_eq!(s.last_id, "A2");
    assert_eq!(s.last_result, "commit bbb");
    assert_eq!(s.last_finished, "2026-12-15 11:30:00");
    let _ = fs::remove_dir_all(&d);
}

#[test]
fn scan_of_a_missing_folder_is_empty() {
    assert_eq!(scan_queue(std::path::Path::new("/nonexistent/queue"), "2026-12-15"), QueueStats::default());
}

#[test]
fn failing_needs_three_fails_in_the_last_ten_lines() {
    let ok: Vec<String> = ["start A", "A DONE", "start B", "B FAIL x"].iter().map(|s| s.to_string()).collect();
    assert!(!is_failing(&ok));
    let bad: Vec<String> = ["a FAIL", "b fail", "ok", "c Fail"].iter().map(|s| s.to_string()).collect();
    assert!(is_failing(&bad));
    let mut old: Vec<String> = vec!["x FAIL".into(), "y FAIL".into(), "z FAIL".into()];
    for i in 0..10 {
        old.push(format!("fine {}", i));
    }
    assert!(!is_failing(&old));
}

fn machine(state: &str) -> Machine {
    Machine { id: "m1".into(), name: "M1 Pro".into(), state: state.into(), queued: 12, ..Default::default() }
}

#[test]
fn busy_machine_becomes_a_running_card_with_job_and_stats() {
    let mut m = machine("busy");
    m.current = Some(Job { id: "G1".into(), title: "Hub Dust Prop".into(), ..Default::default() });
    m.log_tail = vec!["l1".into(), "l2".into(), "l3".into(), "l4".into()];
    let s = QueueStats { done_today: 7, last_id: "G0".into(), last_result: "commit abc".into(), last_finished: "2026-12-15 11:00:00".into() };
    let c = card_from(&m, Some(&s), "12:07:41", None);
    assert!(c.online);
    assert_eq!(c.worker_state, "running");
    assert_eq!(c.job, "G1 Hub Dust Prop");
    assert_eq!(c.done_today, Some(7));
    assert_eq!(c.queued, 12);
    assert_eq!(c.log, vec!["l2", "l3", "l4"]);
    assert_eq!(c.last_result, "G0: commit abc");
    assert_eq!(c.updated, "12:07:41");
}

#[test]
fn running_with_many_fails_is_failing() {
    let mut m = machine("busy");
    m.log_tail = vec!["a FAIL".into(), "b FAIL".into(), "c FAIL".into()];
    assert_eq!(card_from(&m, None, "t", None).worker_state, "failing");
}

#[test]
fn paused_and_idle_map_through() {
    let mut p = machine("paused");
    p.state_reason = String::new();
    let c = card_from(&p, None, "t", None);
    assert!(c.online);
    assert_eq!(c.worker_state, "paused");
    assert_eq!(c.note, "worker paused");
    assert_eq!(card_from(&machine("idle"), None, "t", None).worker_state, "idle");
    assert_eq!(card_from(&machine("idle"), None, "t", None).done_today, None);
}

#[test]
fn offline_machine_says_no_data_with_its_reason() {
    let mut m = machine("offline");
    m.state_reason = "dashboard feed unreachable".into();
    let c = card_from(&m, None, "t", None);
    assert!(!c.online);
    assert_eq!(c.worker_state, "no data");
    assert_eq!(c.note, "dashboard feed unreachable");
}

#[test]
fn remembered_data_is_offline_and_says_when_it_was_seen() {
    let mut m = machine("busy");
    m.current = Some(Job { id: "X1".into(), title: "Old job".into(), ..Default::default() });
    let c = card_from(&m, None, "t", Some("2026-12-14 20:00:00"));
    assert!(!c.online);
    assert_eq!(c.worker_state, "running");
    assert_eq!(c.job, "X1 Old job");
    assert_eq!(c.note, "no live data, last seen 2026-12-14 20:00:00");
}

#[test]
fn long_text_is_clipped_and_has_no_em_dash() {
    let mut m = machine("busy");
    m.current = Some(Job { id: "G9".into(), title: "x".repeat(100), ..Default::default() });
    let c = card_from(&m, None, "t", None);
    assert!(c.job.chars().count() <= 44);
    assert!(c.job.ends_with("..."));
}

#[test]
fn m5_extras_read_model_mode_progress_and_battery() {
    use wm_core::cards::{m5_extras, model_label, Card};
    assert_eq!(model_label("qwen/qwen3-coder-30b"), "30B");
    assert_eq!(model_label("qwen/qwen2.5-coder-14b"), "14B");
    let d = std::env::temp_dir().join(format!("wm-m5x-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&d);
    std::fs::create_dir_all(d.join("w/queue")).unwrap();
    std::fs::write(d.join("w/queue/status.json"), r#"{"state":"working","model":"qwen/qwen2.5-coder-14b","done":213,"total":496,"backlog":54}"#).unwrap();
    std::fs::write(d.join("w/prio.mode"), "low\n").unwrap();
    let mut c = Card::default();
    c.worker_state = "running".into();
    m5_extras(&mut c, &d.join("w"), &d);
    assert_eq!(c.extra, vec!["model 14B", "priority low", "done 213/496", "backlog 54"]);
    assert_eq!(c.worker_state, "running");
    std::fs::write(d.join("m5-on-battery.flag"), "").unwrap();
    m5_extras(&mut c, &d.join("w"), &d);
    assert_eq!(c.worker_state, "paused");
    assert_eq!(c.note, "paused on battery");
    // missing files never panic
    let mut e = Card::default();
    m5_extras(&mut e, &d.join("nope"), &d.join("nope2"));
    let _ = std::fs::remove_dir_all(&d);
}
